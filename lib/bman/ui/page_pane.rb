module BMan
  module UI
    class PagePane
      def initialize(document:, viewport:, search:, selected: nil, hints: nil)
        @document = document
        @viewport = viewport
        @search = search
        @selected = selected
        @hints = hints
      end

      def draw(screen, area)
        area.height.times do |offset|
          screen.put(area.row + offset, area.col, render(@viewport.top + offset, area.width))
        end
      end

      private

      def render(number, width)
        line = @document.lines[number]
        return " " * width unless line

        text = line.text[0, width].dup
        styles = styles_for(line, number, text.length)
        overlay_hints(text, styles, number, width)
        painted = text.each_char.zip(styles).chunk_while { |a, b| a.last == b.last }.map do |run|
          Ansi.paint(run.map(&:first).join, run.first.last)
        end

        painted.join + " " * (width - text.length)
      end

      def styles_for(line, number, length)
        styles = Array.new(length) { |column| line.styles[column] }
        node = @document.node_at(number)
        styles.map! { |style| style && :heading } if node.start_line == number && !node.item?
        mark_references(styles, number)
        highlight(styles, number)
      end

      def mark_references(styles, number)
        @document.references_on(number).each do |reference|
          style = reference == @selected ? :selected_reference : :reference
          reference.spans.each { |span| fill(styles, span.columns, style) if span.line == number }
        end
      end

      def fill(styles, columns, style)
        columns.each { |column| styles[column] = style if column < styles.size }
      end

      def overlay_hints(text, styles, number, width)
        @hints&.spots_on(number)&.each do |spot|
          next if spot.column >= width

          text << " " * [spot.column + 1 - text.length, 0].max
          text[spot.column] = spot.letter
          styles[spot.column] = :hint
        end
      end

      def highlight(styles, number)
        return styles unless @search

        @search.matches_on(number).each do |match|
          fill(styles, match.columns, match == @search.current ? :current_match : :match)
        end
        styles
      end
    end
  end
end
