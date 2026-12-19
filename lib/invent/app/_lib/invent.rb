require 'steadfast'
require 'prism'
require 'syntax_tree'

export self

module ::Invent
  extend self

  def html(html = nil, &block)
    html ? HTML.new(html) : HTML.new(block)
  end

  def markdown(md)
    Markdown.new(md)
  end

  class HTML
    attr_reader :html

    def initialize(html)
      @html = html.is_a?(String) ? html : Papercraft.html(&html)
    end
  end

  class Markdown
    attr_reader :md

    def initialize(md)
      @md = md
    end
  end
end

def format_src(src)
  SyntaxTree.format(src).gsub(/\n{2,}/m, "\n")
rescue SyntaxTree::Parser::ParseError => e
  puts '*' * 40
  puts e.message
  puts e.backtrace.join("\n")
  puts src
  exit!(1)
end

def make_live_renderer(path, **opts)
  sections = get_sections(path)
  ast = make_renderer_ast(sections, **opts)
  Steadfast.eval_ast(ast, binding:, translate_backtrace: true)
end

def make_renderer_ast(sections, **opts)
  return Steadfast.quote {
    -> { }
  } if sections.nil?

  Steadfast.quote(binding) {
    -> {
      unquote sections.map { make_section_renderer(it, **opts) }
    }
  }
end

def make_section_renderer(section, **opts)
  ctx = {
    binding: -> { binding }.()
  }
  klass = section.is_a?(MarkdownSection) ? 'md' : 'code'
  Steadfast.quote(binding) {
    section(id: unquote(section.id), class: unquote(klass)) {
      unquote {
        case section
        when MarkdownSection
          markdown_section_ast(section, ctx)
        when CodeSection
          # quote {
          #   p 'code!!!'
          # }
          code_section_ast(section, ctx, **opts)
        else
          raise NotImplementedError
        end
      }
    }
  }
end

def markdown_section_ast(section, ctx)
  Steadfast.quote(binding) {
    markdown(unquote(section.markdown))
  }
end

def code_section_ast(section, ctx, **opts)
  return_value_ast = eval_section(section, ctx, **opts)
  loc = section.location
  href = "zed://file#{loc}"
  Steadfast.quote(binding) {
    div(class: 'code-content') {
      div(class: 'code-extra') {
        span(class: 'copy-btn', title: 'Copy') {
          unquote(svg_icon_copy)
        }
        a(href: unquote(href), title: 'Go to source file') {
          unquote(svg_icon_jump_to_src)
        }
      }
      unquote(code_block_ast(section.source_code))
    }
    div(class: 'eval-content') {
      unquote(return_value_ast)
    }
  }
end

def svg_icon_jump_to_src
  Steadfast.quote {
    svg(viewBox:"0 0 24 24", width: 16, height: 16, fill: "none",
      stroke: "currentColor", stroke_width: 2, stroke_linecap: "round",
      stroke_linejoin: "round", aria_hidden: "true") {
        
      path(d: "M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6")
      polyline(points: "15 3 21 3 21 9")
      line(x1: 10, y1: 14, x2: 21, y2: 3)
    }
  }
end

def svg_icon_copy
  Steadfast.quote {
    svg(viewBox:"0 0 24 24", width: 16, height: 16, fill: "none",
      stroke: "currentColor", stroke_width: 2, stroke_linecap: "round",
      stroke_linejoin: "round", aria_hidden: "true") {

      rect(x: 9, y: 9, width: 13, height: 13, rx: 2, ry: 2)
      path(d: "M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1")
    }
  }
end

def eval_section(section, ctx, **opts)
  ast = section.ast

  value = begin
    Steadfast.eval_ast(ast, binding: ctx[:binding], translate_backtrace: true)
  rescue => e
    e
  end

  value_html_ast(value, **opts)
end

def value_html_ast(value, **opts)
  case value
  when nil, true, false, Integer, Float, Symbol, String, Class, Module
    Steadfast.quote(binding) {
      div(class: 'value') {
        span(unquote(value.inspect))
      }
    }
  when Array
    value_html_ast_array(value)
  when Hash
    value_html_ast_hash(value)
  when Set
    value_html_ast_set(value)
  when Exception
    value_html_ast_exception(value, **opts)
  when Steadfast::P::Node
    value_html_ast_node(value)
  when Invent::HTML
    Steadfast.quote(binding) {
      div(class: 'value') {
        raw(unquote(value.html))
      }
    }
  when Invent::Markdown
    Steadfast.quote(binding) {
      div(class: 'value') {
        markdown(unquote(value.md))
      }
    }
  else
    Steadfast.quote(binding) { span(unquote(value.inspect)) }
  end
end

def value_html_ast_array(value)
  value_html_ast_container(value, '[', ']') { value_html_ast(it) }
end

def value_html_ast_hash(value)
  value_html_ast_container(value, '{', '}') { value_html_ast_hash_kv_pair(it) }
end

def value_html_ast_set(value)
  value_html_ast_container(value, 'Set(', ')') { value_html_ast(it) }
end

def value_html_ast_container(value, open_marker, close_marker)
  items = value.take(20)
  if value.size > 20
    elided = value.size - 20
  end

  Steadfast.quote(binding) {
    div(class: 'value container') {
      div(class: 'open_marker') {
        input(type: 'checkbox')
        span(unquote(open_marker))
      }
      div(class: 'items') {
        unquote {
          if elided
            last_ast = quote {
              span("(#{unquote(elided)} more elided)", class: 'elided')
            }
          else
            *items, last_item = items
            last_ast = last_item ? yield(last_item) : :__nop__
          end
          
          last_item = quote {
            div(class: 'last-item') {
              unquote(last_ast)
              div(class: 'close_marker') {
                span(unquote(close_marker))
              }    
            }
          }
          items = items.map { yield(it) }
          [*items, last_item].compact
        }
      }
    }
  }
end

def value_html_ast_exception(value, **opts)
  bt = value.backtrace.take_while { it !~ /Kernel#eval/}
  root = opts[:root]
  md = "**#{value.class}**: #{value.message}"
  Steadfast.quote(binding) {
    div(class: 'value') {
      markdown(unquote(md))
      ul {
        unquote bt.map { |e|
          m = e.match(/^([^\:]+\:\d+)\:(.+)/)
          location = m[1].gsub(root, '')
          href = "zed://file#{m[1]}"
          site = m[2]
          quote {
            li {
              a(unquote(location), href: unquote(href))
              span(unquote(" #{site}"))
            }
          }
        }
      }
    }
  }
end

def value_html_ast_node(value)
  src = format_src(Steadfast.to_source(value))
  md = "```ruby\n#{src}\n```"
  Steadfast.quote(binding) {
    div(class: 'value container') {
      div(class: 'open_marker') {
        span('AST:')
      }
      div(class: 'items') {
        div(class: 'value') {
          markdown(unquote(md))
        }
      }
    }
  }
end

def value_html_ast_hash_kv_pair(item)
  k, v = item
  Steadfast.quote(binding) {
    div(class: 'kv-pair') {
      unquote(value_html_ast(k))
      span '=>'
      unquote(value_html_ast(v))
    }
    
  }
end

def code_block_ast(source_code)
  md = "```ruby\n#{source_code}\n```"
  Steadfast.quote(binding) { markdown(unquote(md)) }
end

def get_sections(path)
  opts = {
    raise_error: true,
    attach_comments: true,
    filepath: path
  }
  program_node = Ruby::Prism.parse(IO.read(path), **opts).value
  program_node.send(:source).__filename__ = path
  statements = program_node.statements

  sections = []
  current_section = nil
  last_loc = nil

  emit_comments = ->(comments) {
    return if comments.empty?

    if current_section.is_a?(CodeSection)
      sections << current_section
      current_section = nil
    end
    current_section ||= MarkdownSection.new
    comments.each { current_section << it }
  }

  emit_code = ->(node) {
    case current_section
    when MarkdownSection
      sections << current_section
      current_section = nil
    when CodeSection
      if last_loc && node.location.start_line >= last_loc.end_line + 2
        sections << current_section
        current_section = nil
      end
    end
    current_section ||= CodeSection.new
    current_section << node
    last_loc = node.location
  }

  comments = statements.comments.dup
  statements.body.each { |n|
    cc, comments = comments.partition { it.location.start_line < n.location.start_line }
    emit_comments.(cc)
    emit_code.(n)
  }
  emit_comments.(comments)

  sections << current_section if current_section
end

class MarkdownSection
  def initialize
    @lines = []
  end

  def <<(comment)
    slc = comment.slice
    @lines << slc.gsub(/^#( )?/, '')
  end

  def markdown
    @lines.join("\n")
  end

  def id
    'markdown-id'
  end
end

class CodeSection
  def initialize
    @nodes = []
  end

  def <<(node)
    @nodes << node
  end

  def id
    'some-id'
  end

  def location
    loc = @nodes.first.location
    src_loc = "#{loc.send(:source).__filename__}:#{loc.start_line}"
    Steadfast::SourceMapping.translate_backtrace([src_loc]).first
  end

  def ast
    Steadfast.quote(binding) {
      unquote @nodes
    }
  end

  def source_code
    @nodes.map { it.location.slice }.join("\n")
  end
end
