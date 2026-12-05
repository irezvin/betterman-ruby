module BMan
  module Markdown
    class TableRenderer
      MIN_COLUMN = 3

      def initialize(table, inline:, width:)
        @header = table.header.map { |cell| inline.parse(cell, style: :bold) }
        @rows = table.rows.map { |row| Array.new(@header.size) { |column| inline.parse(row[column].to_s) } }
        @alignments = table.alignments
        @width = width
      end

      def render = fits_as_grid? ? grid : stacked

      private

      def fits_as_grid? = @header.size * (MIN_COLUMN + 3) + 1 <= @width

      def stacked
        records = @rows.map do |row|
          @header.zip(row).flat_map do |name, value|
            Wrapper.wrap(name + Glyph.string(": ") + value, @width)
          end
        end

        records.flat_map { |lines| [border("─" * [@width, 1].max), *lines] }
      end

      def grid
        @widths = fit_columns
        header = render_row(@header)
        body = @rows.map { |row| render_row(row) }
        separate = body.any? { |lines| lines.size > 1 }
        body = body.flat_map.with_index { |lines, index| separate && index.positive? ? [rule("├┼┤"), *lines] : lines }

        [rule("┌┬┐"), *header, rule("├┼┤"), *body, rule("└┴┘")]
      end

      def fit_columns
        widths = [@header, *@rows].transpose.map { |column| [column.map(&:size).max, 1].max }
        available = @width - 3 * widths.size - 1

        while widths.sum > available && widths.max > MIN_COLUMN
          widths[widths.index(widths.max)] -= 1
        end

        widths
      end

      def rule(corners)
        left, middle, right = corners.chars
        border(left + @widths.map { |size| "─" * (size + 2) }.join(middle) + right)
      end

      def render_row(cells)
        wrapped = cells.zip(@widths).map { |cell, size| Wrapper.wrap(cell, size) }
        height = wrapped.map(&:size).max

        Array.new(height) do |line|
          columns = wrapped.each_with_index.map { |lines, column| pad(lines.fetch(line, []), column) }
          border("│ ") + columns.reduce { |row, cell| row + border(" │ ") + cell } + border(" │")
        end
      end

      def pad(glyphs, column)
        space = @widths[column] - glyphs.size
        before = { left: 0, right: space, center: space / 2 }.fetch(@alignments[column])

        Glyph.string(" " * before) + glyphs + Glyph.string(" " * (space - before))
      end

      def border(text) = Glyph.string(text, style: :dim)
    end
  end
end
