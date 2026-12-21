# frozen_string_literal: true

require 'digest/sha2'

module Invent
  class MarkdownSection
    def initialize
      @lines = []
    end

    def <<(comment)
      text = comment.slice
      return if text == '# frozen_string_literal: true'

      @lines << text.gsub(/^#( )?/, '')
    end

    def markdown
      @md ||= @lines.join("\n")
    end

    def id
      @id ||= Digest::SHA2.hexdigest(markdown)
    end
  end
end
