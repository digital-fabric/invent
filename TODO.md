- [ ] Figure out caching for invent documents
  - [ ] Granularity - document / section
  - [ ] Do we keep the binding - and do we "fork" the binding?
  - [ ] The cache value - do we keep the source value, the generated AST, the
        rendered result, or all?

# More ways to control output of code

- Right now, code separated by two newline chars is put in separate code
  sections.
- Also, there's no way to repress showing the computation result.

## Repress Computation Result

We can do this with a magic comment

```ruby
# Show value
foo

foo # :no-output
```

## Merging Separate Code Sections

```ruby
# :section
foo

bar
```

The section will run to the end, or until a new Markdown section
