module BMan
  module Markdown
    module LineWrapper
      LEAD = /\A *(?:(?:[-*+]|\d{1,9}[.)]|>) +(?:\[[ xX]\] +)?)*/

      module_function

      def wrap(glyphs, width)
        hanging = hanging_indent(glyphs, width)
        pieces = []

        while glyphs.size > width
          cut = width.downto(hanging + 1).find { glyphs[it].space? } || width
          pieces << glyphs.take(cut)
          glyphs = Layout::Glyph.string(" " * hanging) + glyphs.drop(cut).drop_while(&:space?)
        end

        pieces << glyphs
      end

      def hanging_indent(glyphs, width)
        size = glyphs.map(&:char).join[LEAD].length
        size < width / 2 ? size : 0
      end
    end
  end
end
