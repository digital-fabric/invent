# frozen_string_literal: true

require 'steadfast'

module Invent
  module Render
    extend self

    # TODO:
    def make_renderer(sections, **)
      ast = make_template_ast(sections, **)
      lambda = Steadfast.eval_ast(ast, binding:, translate_backtrace: true)

      # Workaround for Papercraft for eval'd templates:
      eval_template_workaround(lambda)
    end

    private

    def make_template_ast(sections, **)
      return Steadfast.quote {
        -> { }
      } if sections.nil?

      ctx = {
        binding: Object.new.instance_eval { binding }
      }
      Steadfast.quote(binding) {
        -> {
          unquote sections.map { make_section_ast(it, ctx, **) }
        }
      }
    end

    def make_section_ast(section, ctx, **)
      klass = section.is_a?(MarkdownSection) ? 'md' : 'code'
      Steadfast.quote(binding) {
        section(id: unquote(section.id), class: unquote(klass)) {
          unquote {
            case section
            when MarkdownSection
              markdown_section_ast(section, ctx)
            when CodeSection
              code_section_ast(section, ctx, **)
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

    def code_section_ast(section, ctx, **)
      return_value = Evaluate.eval_section(section, ctx[:binding])
      ast = value_html_ast(return_value, **)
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
          unquote(ast)
        }
      }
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
      src = Invent.format_source(Steadfast.to_source(value))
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


    # Workaround for Papercraft not being able to compile eval'd templates
    def eval_template_workaround(template)
      ast = Steadfast.to_ast(template)
      src = Invent.format_source(Steadfast.to_source(ast))
      tmp_fn = "/tmp/invent-#{SecureRandom.hex(8)}.rb"
      IO.write(tmp_fn, src)
      eval(IO.read(tmp_fn), binding, tmp_fn)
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
  end
end
