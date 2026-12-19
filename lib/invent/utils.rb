# frozen_string_literal: true

require 'syntax_tree'

module Invent
  def self.format_source(source)
    SyntaxTree.format(source).gsub(/\n{2,}/m, "\n")
  rescue SyntaxTree::Parser::ParseError => e
    puts '*' * 40
    puts e.message
    puts e.backtrace.join("\n")
    puts source
    exit!(1)
  end
end
