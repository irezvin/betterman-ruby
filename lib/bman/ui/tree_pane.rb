module BMan
  module UI
    class TreePane
      Row = Data.define(:node, :level, :expanded)

      attr_accessor :cursor

      def initialize(document)
        @document = document
        @toggled = {}
        @toggled_in_filter = {}
        @filter = nil
        @current = document.root
        @unfolded_for = nil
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

      def filter=(nodes)
        return if nodes.equal?(@filter)

        @filter = nodes
        @toggled_in_filter = {}
      end

      def folds
        [@toggled, @toggled_in_filter].map { |toggles| toggles.transform_keys(&:path) }
      end

      def restore_folds(folds)
        @toggled, @toggled_in_filter = folds.map do |toggles|
          toggles.transform_keys { |path| @document.node_for_path(path) }
        end
      end

      def rows
        rows_under(@document.root, 0)
      end

      def draw(screen, area, focused:)
        @unfolded_for = nil unless focused
        visible = rows
        @height = area.height
        keep_in_view(visible, focused ? @cursor : @current) if @follow

        area.height.times do |line|
          row = visible[@offset + line]
          screen.put(area.row + line, area.col, render(row, area.width, focused))
        end
      end

      def focus
        @unfolded_for = @current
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

      def move_to_first = move(-rows.size)

      def move_to_last = move(rows.size)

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

        if expanded?(@cursor) && foldable?(@cursor)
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
        if foldable?(row.node) && column.between?(marker_column, marker_column + 1)
          toggle(row.node)
          @follow = false
          nil
        else
          row.node
        end
      end

      private

      def rows_under(node, level)
        shown_children(node).flat_map do |child|
          expanded = expanded?(child)
          nested = expanded ? rows_under(child, level + 1) : []
          [Row.new(node: child, level: level, expanded: expanded), *nested]
        end
      end

      def shown_children(node)
        @filter ? node.children.select { |child| @filter.include?(child) } : node.children
      end

      def foldable?(node) = !shown_children(node).empty?

      def toggles = @filter ? @toggled_in_filter : @toggled

      def expanded?(node)
        toggles.fetch(node) { !@filter.nil? || (@unfolded_for || @current).lineage.include?(node) }
      end

      def toggle(node)
        toggles[node] = !expanded?(node)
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

        marker = if !foldable?(row.node) then "  "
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
