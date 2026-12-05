module BMan
  module UI
    class Dropdown
      MIN_WIDTH = 20
      MAX_WIDTH = 60

      attr_reader :segment

      def initialize(segment, screen_height:, screen_width:)
        @segment = segment
        @nodes = segment.choices
        @index = @nodes.index(segment.selected) || 0
        @area = place(screen_height, screen_width)
        @offset = 0
        keep_in_view
      end

      def selected = @nodes[@index]

      def move(step)
        @index = (@index + step).clamp(0, @nodes.size - 1)
        keep_in_view
      end

      def node_at(row, col)
        return unless @area.cover?(row, col)

        @nodes[@offset + row - @area.row]
      end

      def draw(screen)
        @area.height.times do |line|
          position = @offset + line
          node = @nodes[position]
          suffix = node.leaf? ? " " : "▸"
          label = " #{Ansi.fit(node.title, @area.width - 3)}#{suffix} "
          screen.put(@area.row + line, @area.col, Ansi.paint(label, position == @index ? :menu_selected : :menu))
        end
      end

      private

      def place(screen_height, screen_width)
        longest = @nodes.map { |node| node.title.length }.max
        width = (longest + 3).clamp(MIN_WIDTH, MAX_WIDTH).clamp(..screen_width)
        height = [@nodes.size, screen_height - 2].min
        col = (segment.col - 1).clamp(0, screen_width - width)
        Screen::Area.new(row: 1, col: col, width: width, height: height)
      end

      def keep_in_view
        @offset = @index if @index < @offset
        @offset = @index - @area.height + 1 if @index >= @offset + @area.height
      end
    end
  end
end
