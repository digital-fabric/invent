# frozen_string_literal: true

# ## Building an HTML DSL with Steadfast

# Generating HTML using Ruby is great. You just write Ruby, and you can mix HTML
# tags and arbitrary template logic very easily. Let's see how we can build a
# DSL for generating HTML using Steadfast.
# 
# Suppose we have the following template:

template = ->(msg) {
  div {
    h1 'Hi!'
    if msg
      p 'Bye'
    end
  }
}

# What we need to do is to be able to take those different method calls and turn
# them into statements that add strings containing pieces of HTML code into a
# buffer. We want our *compiled* template to look something like this:

->(__buffer__, msg) {
  __buffer__ << "<div><h1>Hi</h1>"
  if msg
    __buffer__ << "<p>#{msg}</p>"
  end
  __buffer__ << "</div>"
}

# As you can see, the above example not only emits all necessary HTML, it also
# optimizes the HTML generation by concatenating as much of the "static" parts
# in one string, breaking them into separate strings only when there's some
# logic that needs to inject a dynamic value into the HTML.
#
# Let see how we can achieve this. To start, we can identify all the different
# calls that should emit HTML. Those calls have no receiver, so we can use
# pattern matching to match all such calls. Notice that `Steadfast.find_all`
# returns an array of matching nodes, and you can see in the result below that
# we get *all* of the HTML tag calls, even those that are nested:

P = Steadfast::P
ast = Steadfast.to_ast(template)
Steadfast.find_all(ast) { it in P::CallNode(receiver: nil) }

# ## Rewriting AST Nodes
#
# Now that we know how to find those specific AST nodes, we can rewrite them
# such that instead of the call, we'll emit HTML to a buffer. Let's start with
# the simple case, a HTML tag without nested elementes, i.e. without a block::

l = -> { h1 'Hello!' }
ast = Steadfast.to_ast(l)

# We can use `Steadfast.rewrite`, which will return a copy of the AST with the
# modifications we made. So we know what we want to replace, but we also need a
# way to generate a replacement. We can do this using `Steadfast.quote`:

Steadfast.quote {
  buffer << '<h1>...</h1>'
}

# So `Steadfast.quote` literally puts quotes on code. It returns the AST of the
# code in the given block. In order to inject expressions into the code, you can
# use `unquote`:

str = "foobar"
Steadfast.quote(binding) {
  buffer << "<h1>#{unquote(str)}</h1>"
}

# Notice that we need to pass the current binding to `quote`, such that
# `unquote` will have access to the local variable `str`. In essence, we've
# created a code template, were we can inject different expressions and values
# in order to create custom pieces of code.
# 
# Let's turn our attention now to `Steadfast.rewrite`, which lets us create
# modified copies of ASTs (Prism ASTs are considered immutable and should not be
# modified in place.) We call `Steadfast.rewrite` with a block, which will be
# invoked for each node in the given AST. The block should return either the
# node it receives as an argument, or a replacement node:

ast = Steadfast.quote { x + 42 }
Steadfast.rewrite(ast) { |n|
  if n in P::IntegerNode
    Steadfast.quote { 43 }
  else
    n
  end
}

# Now that we understand how to use `quote` and `rewrite`, let's put this
# together. We want to replace all receiver-less call nodes with an expression
# that looks like `__buffer__ << "..."`. Let's take a simple template with no
# nested tags:
ast = Steadfast.quote {
  ->(msg) {
    h1 'Hi'
    if msg
      p msg
    end
  }
}
Steadfast.rewrite(ast) { |n|
  next n if !(n in P::CallNode(receiver: nil))

  tag = n.name
  text_node = n.arguments&.arguments[0]
  Steadfast.quote(binding) {
    (
      __buffer__ << unquote("<#{tag}>")
      __buffer__ << unquote(text_node)
      __buffer__ << unquote("</#{tag}>")
    )
  }
}

# The resulting code is maybe not optimal, but let's leave optimizations to
# later. We can now see if we can add support for nested tags. Before we do so,
# let's first refactor our code such that we can operate recursively:

def rewrite_html_tag(node, &rewrite_block)
  tag = node.name
  if node.block
    Steadfast.quote { with_block }
    Steadfast.quote(binding) {
        __buffer__ << unquote("<#{tag}>")
          unquote {
            Steadfast.rewrite(node.block.body, &rewrite_block)
          }
        __buffer__ << unquote("</#{tag}>")
    }
  elsif node.arguments && node.arguments.arguments.size == 1
    text_node = node.arguments.arguments[0]
    Steadfast.quote(binding) {
      (
        __buffer__ << unquote("<#{tag}>")
        __buffer__ << unquote(text_node)
        __buffer__ << unquote("</#{tag}>")
      )
    }
  else
    raise NotImplementedError
  end
end

ast = Steadfast.quote {
  ->(msg) {
    div {
      h1 'Hi'
      if msg
        p msg
      end
    }
  }
}
Steadfast.rewrite(ast) { |n, &rewrite_block|
  next n if !(n in P::CallNode(receiver: nil))

  rewrite_html_tag(n, &rewrite_block)
}

# Notice how `Steadfast.rewrite` passes `&rewrite_block` to the rewrite block, a
# reference to itself that we can use to run rewrite nodes reecursively, as we
# do in `#rewrite_html_tag`.

# ## Optimizing and Cleaning Up
#
# While the rewritten AST works fine, we can observe that there are lots of
# separate small writes to the buffer. Is there a way for us to coalesce those
# writes to the bare minimum? One way is for us to store bits of HTML we need to
# generate in a temporary buffer at compile time, and flush that buffer whenever
# necessary. There are two places where we have to flush the buffer: when
# executing any code that's not HTML tags (such as control flow), and whenver we
# need to emit a dynamic value. Otherwise, all of those literal strings - we can
# buffer them, and only emit them we need to flush the buffer: 

def emit_html_tag(tmp_buffer, statements, node, rewrite_block)
  tag = node.name
  tmp_buffer << "<#{tag}>"
  if node.block
    statements << rewrite_statements(tmp_buffer, node.block.body, rewrite_block, outer_body: false)
  elsif node.arguments && node.arguments.arguments.size == 1
    arg_node = node.arguments.arguments[0]
    if arg_node.static_literal?
      tmp_buffer << Steadfast.eval_ast(arg_node)
    else
      flush_tmp_buffer(statements, tmp_buffer)
      statements << Steadfast.quote(binding) {
        (__buffer__ << unquote(arg_node))
      }
    end
  end
  tmp_buffer << "</#{tag}>"
end

# The `emit_html_tag` method is called for each HTML tag, but instead of
# directly emitting code by returning an AST, we instead emit statements to a
# `statements` array, and we also keep track of a `tmp_buffer` for pending HTML
# strings. We do the same for `flush_tmp_buffer`, which generates an expression
# to emit the pending HTML to the buffer and adds it to `statements`.

def flush_tmp_buffer(statements, tmp_buffer)
  return if tmp_buffer.empty?

  statements << Steadfast.quote(binding) {
    __buffer__ << unquote(tmp_buffer)
  }
  tmp_buffer.clear
end

# Finally, we intercept each `StatementsNode`, which represents a contiguous
# block of code, for example, inside of an if statement, or a block. The
# `rewrite_statements` method is responsible for managing state: we need to
# track the temporary buffer and the array of statements while rewriting HTML
# tags. We also add a `compile_template` method that initializes the temporary
# buffer and rewrites the template using `rewrite_statements`:

def rewrite_statements(tmp_buffer, node, rewrite_block, outer_body:)
  statements = []

  node.body.each { |n|
    if n in P::CallNode(receiver: nil)
      emit_html_tag(tmp_buffer, statements, n, rewrite_block)
    else
      flush_tmp_buffer(statements, tmp_buffer)
      n2 = Steadfast.rewrite(n, &rewrite_block)
      statements << n2
    end
  }
  flush_tmp_buffer(statements, tmp_buffer)

  # Ensure return value is the buffer
  statements << Steadfast.quote { __buffer__ } if outer_body

  Steadfast.make_statements(statements)
end

def rewrite_template_ast(ast)
  tmp_buffer = +''
  Steadfast.rewrite(ast) do |n, &b|
    if n in P::StatementsNode
      rewrite_statements(tmp_buffer, n, b, outer_body: n == ast.body)
    else
      n
    end
  end
end

ast = Steadfast.quote {
  ->(msg) {
    div {
      h1 'Hi'
      if msg
        p msg
      end
    }
  }
}
rewrite_template_ast(ast)

# That's pretty sweet! One last thing - we want to be able to pass `__buffer__`
# as an argument to the compiled lambda. So instead of `->(msg) { ... }`, we
# want our lambda to have the form `->(__buffer__, msg) { ... }`. In order to do
# this, we'll use `Steadfast.make_node` to synthesize a `__buffer__` parameter
# and inject it int othe list of parameters:

def rewrite_template_params(ast)
  lambda_ast = Steadfast.make_node('->(__buffer__) {}', location: ast)
  lambda_params = lambda_ast.parameters.parameters
  if ast.parameters
    buffer_param = lambda_params.requireds[0]
    Steadfast.rewrite(ast, ast.parameters.parameters => { requireds: [buffer_param, *ast.parameters.parameters.requireds] })
  else
    ast.copy(parameters: lambda_ast.parameters)
  end
end

def rewrite_template_ast(ast)
  tmp_buffer = +''
  ast2 = Steadfast.rewrite(ast) do |n, &b|
    if n in P::StatementsNode
      rewrite_statements(tmp_buffer, n, b, outer_body: n == ast.body)
    else
      n
    end
  end
  rewrite_template_params(ast2)
end
rewrite_template_ast(ast)

# So finally we our template in "compiled", or optimized, form. Let's render
# some HTML. We'll also test how it behaves with different values for the `msg`
# argument:
t = Steadfast.eval_ast(rewrite_template_ast(ast))
[t.(+'', nil), t.(+'', 'Bye')]
