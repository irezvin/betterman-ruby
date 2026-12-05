module BMan
  module UI
    class PagePane
      def initialize(document:, viewport:, search:)
        @document = document
        @viewport = viewport
        @search = search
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

        text = line.text[0, width]
        styles = styles_for(line, number, text.length)
        painted = text.each_char.zip(styles).chunk_while { |a, b| a.last == b.last }.map do |run|
          Ansi.paint(run.map(&:first).join, run.first.last)
        end

        painted.join + " " * (width - text.length)
      end

      def styles_for(line, number, length)
        styles = Array.new(length) { |column| line.styles[column] }
        node = @document.node_at(number)
        styles.map! { |style| style && :heading } if node.start_line == number && !node.item?
        highlight(styles, number)
      end

      def highlight(styles, number)
        return styles unless @search

        @search.matches_on(number).each do |match|
          style = match == @search.current ? :current_match : :match
          match.columns.each { |column| styles[column] = style if column < styles.size }
        end
        styles
      end
    end
  end
end
