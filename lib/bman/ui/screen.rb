module BMan
  module UI
    class Screen
      Area = Data.define(:row, :col, :width, :height) do
        def cover?(y, x) = y >= row && y < row + height && x >= col && x < col + width
      end

      def initialize
        @buffer = +""
      end

      def put(row, col, text)
        @buffer << "\e[#{row + 1};#{col + 1}H" << text
      end

      def to_s = "\e[?2026h#{@buffer}\e[?2026l"
    end
  end
end
