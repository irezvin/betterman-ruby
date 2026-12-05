module BMan
  module UI
    class StatusBar
      HINTS = {
        page: "/ search  m menu  tab tree  t sidebar  [ ] headings  q quit",
        tree: "j/k move  h/l fold  enter open  tab page  q quit",
        menu: "j/k move  h/l level  enter open  esc close",
        typing: "^n next  ^p previous  enter confirm  tab to tree  esc cancel",
        found: "n next  p previous  / new search  esc clear"
      }.freeze

      def initialize(mode:, search:, progress:)
        @mode = mode
        @search = search
        @progress = progress
      end

      def draw(screen, row, width)
        right = " #{@progress}% "
        left = Ansi.fit(" #{message}", width - right.length)
        screen.put(row, 0, Ansi.paint(left + right, :reverse))
      end

      private

      def message
        return HINTS.fetch(@mode) unless @search

        cursor = @mode == :typing ? "█" : ""
        hint = HINTS.fetch(@mode == :page ? :found : @mode)
        "/#{@search.query}#{cursor}  #{counter}   #{hint}"
      end

      def counter
        return "" if @search.query.empty?
        return "[no matches]" unless @search.found?

        "[#{@search.index + 1}/#{@search.matches.size}]"
      end
    end
  end
end
