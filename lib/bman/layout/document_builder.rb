module BMan
  module Layout
    class DocumentBuilder
      CONTROL = /[[:cntrl:]]/
      VISIBLE_BLANKS = [:added_change, :removed_change].freeze

      def initialize(title)
        @title = title
      end

      def build(rows)
        raise Error, "#{@title}: the document is empty" if rows.empty?

        lines = rows.map { styled_line(it) }
        root, owners = outline(rows)
        Document.new(lines: lines, root: root, owners: owners, references: references(rows, lines))
      end

      private

      def styled_line(row)
        last = row.glyphs.rindex { visible?(it) }
        glyphs = last ? row.glyphs[..last] : []
        StyledLine.new(glyphs.map(&:char).join.gsub(CONTROL, " "), glyphs.map(&:style))
      end

      def visible?(glyph) = !glyph.char.match?(/\s/) || VISIBLE_BLANKS.include?(glyph.style)

      def outline(rows)
        root = Node.new(title: @title, kind: :root, start_line: 0)
        stack = [[0, root]]
        slugs = Slugs.new

        owners = rows.map.with_index do |row, index|
          open_heading(stack, row.heading, index, slugs) if row.heading
          stack.last.last
        end

        [root, owners]
      end

      def open_heading(stack, heading, index, slugs)
        stack.pop while stack.last.first >= heading.level
        parent = stack.last.last
        title = heading.text.gsub(CONTROL, " ")
        node = Node.new(
          title: title, kind: parent.root? ? :section : :subsection, start_line: index,
          indent: heading.indent, parent: parent, anchor: slugs.claim(title)
        )
        stack.push([heading.level, node])
      end

      def references(rows, lines)
        spans = {}.compare_by_identity

        rows.each_with_index do |row, number|
          link_runs(row, lines[number].text.length).each do |link, columns|
            (spans[link] ||= []) << Reference::Span.new(line: number, columns: columns)
          end
        end

        spans.map { |link, parts| reference(link, parts, lines) }
      end

      def link_runs(row, length)
        row.glyphs.first(length).each_with_index.chunk_while { |(a, _), (b, _)| a.link.equal?(b.link) }.filter_map do |run|
          link = run.first.first.link
          [link, run.first.last...(run.last.last + 1)] if link
        end
      end

      def reference(link, spans, lines)
        name = spans.map { |span| lines[span.line].text[span.columns] }.join
        Reference.new(name: name, label: name, arguments: link.arguments, spans: spans, fragment: link.fragment)
      end
    end
  end
end
