module BMan
  module Markdown
    class LinkTarget
      attr_reader :arguments, :fragment

      def initialize(arguments:, fragment: nil)
        @arguments = arguments
        @fragment = fragment
      end
    end

    Glyph = Data.define(:char, :style, :link) do
      def self.string(text, style: nil, link: nil)
        text.each_char.map { |char| new(char: char, style: style, link: link) }
      end

      def space? = char == " "

      def newline? = char == "\n"
    end
  end
end
