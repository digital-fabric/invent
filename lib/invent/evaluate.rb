# frozen_string_literal: true

module Invent
  module Evaluate
    extend self

    def eval_section(section, binding)
      ast = section.ast
      begin
        Steadfast.eval_ast(ast, binding:, translate_backtrace: true)
      rescue => e
        e
      end
    end
  end
end
