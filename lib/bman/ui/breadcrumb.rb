module BMan
  module UI
    class Breadcrumb
      Segment = Data.define(:label, :choices, :selected, :col) do
        def cover?(column) = column >= col && column < col + label.length
      end

      SEPARATOR = " › "
      MORE = "…"
      MAX_LABEL = 40
      MIN_LABEL = 6

      attr_reader :segments

      def initialize(node, width)
        @width = width
        @segments = layout(entries_for(node))
      end

      def draw(screen, row, active: nil)
        painted = segments.map do |segment|
          Ansi.paint(segment.label, segment == active ? :bar_active : :bar)
        end

        screen.put(row, 0, [bar(" "), painted.join(bar(SEPARATOR)), bar(" " * padding)].join)
      end

      def segment_at(column) = segments.find { |segment| segment.cover?(column) }

      private

      def bar(text) = Ansi.paint(text, :bar)

      def padding
        last = segments.last
        [@width - last.col - last.label.length, 0].max
      end

      def entries_for(node)
        root, *path = node.lineage
        entries = [[root.title, root.children, path.first]]
        entries += path.map { |step| [step.title, step.siblings, step] }
        entries << [MORE, node.children, nil] unless node.root? || node.leaf?
        entries
      end

      def layout(entries)
        limit = MAX_LABEL
        limit -= 1 while limit > MIN_LABEL && total_length(entries, limit) > @width - 2

        column = 1
        entries.map do |title, choices, selected|
          label = shorten(title, limit)
          segment = Segment.new(label: label, choices: choices, selected: selected, col: column)
          column += label.length + SEPARATOR.length
          segment
        end
      end

      def total_length(entries, limit)
        entries.sum { |title, | shorten(title, limit).length } + SEPARATOR.length * (entries.size - 1)
      end

      def shorten(title, limit)
        title.length > limit ? Ansi.fit(title, limit) : title
      end
    end
  end
end
