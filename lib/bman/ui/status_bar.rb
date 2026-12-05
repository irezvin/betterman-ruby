module BMan
  module UI
    class StatusBar
      HINTS = {
        page: "? help  / search  r refs  m menu  tab tree  t sidebar  q quit",
        tree: "j/k move  h/l fold  enter open  tab page  q quit",
        menu: "j/k move  h/l level  enter open  esc close",
        typing: "^n next  ^p previous  enter confirm  tab to tree  esc cancel",
        found: "n next  p previous  enter open ref  / new search  esc clear",
        hint: "type a highlighted letter to open its reference  q or esc hide"
      }.freeze

      def initialize(mode:, search:, progress:, notice: nil, previous: nil, upcoming: nil)
        @mode = mode
        @search = search
        @progress = progress
        @notice = notice
        @previous = previous
        @upcoming = upcoming
      end

      def draw(screen, row, width)
        right = " #{[*destinations, "#{@progress}%"].join("  ")} "
        left = Ansi.fit(" #{message}", width - right.length)
        screen.put(row, 0, Ansi.paint(left + right, :reverse))
      end

      private

      def destinations
        [
          ("^← back: #{@previous.title}" if @previous),
          ("^→ forward: #{@upcoming.title}" if @upcoming)
        ].compact
      end

      def message
        return @notice if @notice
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
