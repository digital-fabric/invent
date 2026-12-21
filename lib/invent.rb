# frozen_string_literal: true

require 'syntropy'

require 'invent/utils'
require 'invent/document'
require 'invent/code_section'
require 'invent/markdown_section'
require 'invent/evaluate'
require 'invent/render'
require 'invent/viewers'

module Invent
  extend self

  def html(html = nil, &block)
    html ? HTML.new(html) : HTML.new(block)
  end

  def markdown(md)
    Markdown.new(md)
  end
end
