# ## Inventing with ASTs

ast = Steadfast.quote {
  foo.bar.baz
}

ast2 = Steadfast.rewrite(ast) { |n|
  next n if !(n in Steadfast::P::CallNode(name: :baz))

  Steadfast.quote(binding) { unquote(n.receiver) + :baz }
}
