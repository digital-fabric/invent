# frozen_string_literal: true

require 'syntax_tree'

module Invent
  def self.format_source(source)
    SyntaxTree.format(source).gsub(/\n{2,}/m, "\n")
  end
end
