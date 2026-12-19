# frozen_string_literal: true

require 'digest/sha2'

module Invent
  class CodeSection
    def initialize
      @nodes = []
    end

    def <<(node)
      @nodes << node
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
      @source_code ||= @nodes.map { it.location.slice }.join("\n")
    end

    def id
      @id ||= Digest::SHA2.hexdigest(source_code)
    end

  end
end
