module BMan
  module Syntax
    module Theme
      STYLES = {
        "Token.Comment" => :comment,
        "Token.Keyword.Constant" => :constant,
        "Token.Keyword" => :keyword,
        "Token.Operator.Word" => :keyword,
        "Token.Literal.String" => :string,
        "Token.Literal.Number" => :number,
        "Token.Name.Builtin" => :constant,
        "Token.Name.Constant" => :constant,
        "Token.Name.Function" => :definition,
        "Token.Name.Class" => :definition,
        "Token.Name.Namespace" => :definition,
        "Token.Name.Tag" => :definition,
        "Token.Name.Decorator" => :definition
      }.freeze

      def self.style(token_type)
        STYLES.find { |prefix, _| token_type.start_with?(prefix) }&.last
      end
    end
  end
end
