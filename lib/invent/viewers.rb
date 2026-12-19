# frozen_string_literal: true

module Invent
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
