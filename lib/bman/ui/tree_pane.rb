module BMan
  module UI
    class TreePane
      Row = Data.define(:node, :level, :expanded)

      attr_reader :cursor
      attr_writer :filter

      def initialize(document)
        @document = document
        @toggled = {}
        @filter = nil
        @current = document.root
        @cursor = nil
        @offset = 0
        @follow = true
        @height = 1
      end

      def current=(node)
        return if node == @current

        @current = node
        @follow = true
      end

      def rows
        rows_under(@document.root, 0)
      end

      def draw(screen, area, focused:)
        visible = rows
        @height = area.height
        keep_in_view(visible, focused ? @cursor : @current) if @follow

        area.height.times do |line|
          row = visible[@offset + line]
          screen.put(area.row + line, area.col, render(row, area.width, focused))
        end
      end

      def focus
        @cursor = nearest_visible(@current)
        @follow = true
      end

      def move(step)
        visible = rows
        return if visible.empty?

        position = visible.index { |row| row.node == @cursor } || 0
        @cursor = visible[(position + step).clamp(0, visible.size - 1)].node
        @follow = true
      end

      def move_page(direction)
        step = direction * [@height - 1, 1].max
        shift_offset(step)
        move(step)
      end

      def scroll(step)
        @follow = false
        shift_offset(step)
      end

      def expand
        return unless @cursor

        if expanded?(@cursor)
          move(1)
        else
          toggle(@cursor)
        end
      end

      def collapse
        return unless @cursor

        if expanded?(@cursor) && !@cursor.leaf?
          toggle(@cursor)
        elsif !@cursor.parent.root?
          @cursor = @cursor.parent
          @follow = true
        end
      end

      def click(line, column)
        row = rows[@offset + line]
        return unless row

        marker_column = row.level * 2
        if !row.node.leaf? && column.between?(marker_column, marker_column + 1)
          toggle(row.node)
          @follow = false
          nil
        else
          row.node
        end
      end

      private

      def rows_under(node, level)
        children = node.children
        children = children.select { |child| @filter.include?(child) } if @filter

        children.flat_map do |child|
          expanded = expanded?(child)
          nested = expanded ? rows_under(child, level + 1) : []
          [Row.new(node: child, level: level, expanded: expanded), *nested]
        end
      end

      def expanded?(node)
        return true if @filter

        @toggled.fetch(node) { @current.lineage.include?(node) }
      end

      def toggle(node)
        @toggled[node] = !expanded?(node)
      end

      def nearest_visible(node)
        shown = rows.map(&:node)
        node.lineage.reverse.find { |candidate| shown.include?(candidate) } || shown.first
      end

      def keep_in_view(visible, target)
        position = visible.index { |row| row.node == target }
        if position
          @offset = position if position < @offset
          @offset = position - @height + 1 if position >= @offset + @height
        end
        @offset = @offset.clamp(0, max_offset(visible))
      end

      def shift_offset(step)
        @offset = (@offset + step).clamp(0, max_offset(rows))
      end

      def max_offset(visible) = [visible.size - @height, 0].max

      def render(row, width, focused)
        return " " * width unless row

        marker = if row.node.leaf? then "  "
                 elsif row.expanded then "▾ "
                 else "▸ "
                 end
        label = Ansi.fit("#{"  " * row.level}#{marker}#{row.node.title}", width)
        Ansi.paint(label, *style_for(row.node, focused))
      end

      def style_for(node, focused)
        return [:reverse] if focused && node == @cursor
        return [:bar] if node == @current
        return [:bold] if node.kind == :section

        []
      end
    end
  end
end
