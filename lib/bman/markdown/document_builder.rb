module BMan
  module Markdown
    class DocumentBuilder
      FRONT_MATTER = /\A---\n.*?\n---\n/m
      DEFINITION = /\A {0,3}\[(?<key>[^\]^]+)\]:[ \t]+<?(?<url>[^\s>]+)>?.*\z/

      def initialize(path, width)
        @path = path
        @width = width
      end

      def build(source)
        rows = render(source)
        raise Error, "#{@path}: the document is empty" if rows.empty?

        lines = rows.map { styled_line(it) }
        root, owners = outline(rows)
        Document.new(lines: lines, root: root, owners: owners, references: references(rows, lines))
      end

      private

      def render(source)
        text = source.gsub("\r\n", "\n").sub(FRONT_MATTER, "")
        definitions, body = text.lines(chomp: true).map { it.gsub("\t", "    ") }.partition { it.match?(DEFINITION) }
        inline = InlineParser.new(resolver: LinkResolver.new(@path), definitions: definition_table(definitions))

        Renderer.new(inline: inline, width: @width).render(BlockParser.new(body).parse)
      end

      def definition_table(lines)
        lines.to_h { |line| DEFINITION.match(line).then { [it[:key].downcase, it[:url]] } }
      end

      def styled_line(row)
        text = row.glyphs.map(&:char).join.rstrip
        StyledLine.new(text, row.glyphs.map(&:style))
      end

      def outline(rows)
        root = Node.new(title: File.basename(@path), kind: :root, start_line: 0)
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
        node = Node.new(
          title: heading.text, kind: parent.root? ? :section : :subsection, start_line: index,
          indent: heading.indent, parent: parent, anchor: slugs.claim(heading.text)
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
