# frozen_string_literal: true

require 'digest/sha2'

module Invent
  class MarkdownSection
    def initialize
      @last_loc = nil
      @lines = []
    end

    def <<(comment)
      text = comment.slice
      return if text == '# frozen_string_literal: true'

      text = text.gsub(/^#( )?/, '')
      if @last_loc && comment.location.start_line > @last_loc.end_line + 1
        text = "\n\n#{text}"
      end
      @last_loc = comment.location
      @lines << text
    end

    def markdown
      @md ||= @lines.join("\n")
    end

    def id
      @id ||= Digest::SHA2.hexdigest(markdown)
    end
  end
end
