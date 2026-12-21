# frozen_string_literal: true

module Invent
  module Document
    extend self

    def get_sections(path)
      statements = get_statements_ast(path)

      sections = []
      current = nil
      last_loc = nil

      comments = statements.comments.dup
      statements.body.each { |n|
        cc, comments = comments.partition { it.location.start_line < n.location.start_line }
        current = emit_comments(cc, sections, current) if !cc.empty?
        current, last_loc = emit_code(n, sections, current, last_loc)
      }
      current = emit_comments(comments, sections, current) if !comments.empty?
      sections << current if current
    end

    private

    def get_statements_ast(path)
      opts = {
        raise_error: true,
        frozen_string_literal: true,
        attach_comments: true,
        filepath: path
      }
      program_node = Ruby::Prism.parse(IO.read(path), **opts).value
      program_node.send(:source).__filename__ = path
      program_node.statements
    end

    def emit_comments(comments, sections, current)
      return current if comments.empty?

      if current.is_a?(Invent::CodeSection)
        sections << current
        current = nil
      end
      current ||= Invent::MarkdownSection.new
      comments.each { current << it }
      current
    end

    def emit_code(node, sections, current, last_loc)
      case current
      when Invent::MarkdownSection
        sections << current
        current = nil
      when Invent::CodeSection
        if last_loc && node.location.start_line >= last_loc.end_line + 2
          sections << current
          current = nil
        end
      end
      current ||= Invent::CodeSection.new
      current << node
      last_loc = node.location
      [current, last_loc]
    end
  end
end
