module BMan
  module Markdown
    class Renderer
      Glyph = Layout::Glyph
      Row = Layout::Row

      BODY_INDENT = 4
      BULLETS = ["•", "◦", "▪"].freeze
      TASKS = { "[ ] " => "☐ ", "[x] " => "☑ ", "[X] " => "☑ " }.freeze

      def initialize(inline:, width:)
        @inline = inline
        @width = width
      end

      def render(blocks)
        join(blocks.map { |block| render_top(block) })
      end

      private

      def render_top(block)
        return heading(block) if block.is_a?(Blocks::Heading)

        indent(render_block(block, @width - BODY_INDENT, 0), BODY_INDENT)
      end

      def join(groups)
        groups.reject(&:empty?).flat_map { |rows| [Row.new, *rows] }.drop(1)
      end

      def heading(block)
        offset = [block.level - 1, 2].min
        glyphs = @inline.parse(block.text, style: :bold)
        return [] if glyphs.empty?

        title = Layout::Title.new(level: block.level, text: glyphs.map(&:char).join.strip, indent: offset)
        first, *rest = indent(wrapped(glyphs, @width - offset), offset)
        [first.with(heading: title), *rest]
      end

      def render_block(block, width, depth)
        case block
        in Blocks::Paragraph(text:) then wrapped(@inline.parse(text), width)
        in Blocks::Heading(text:) then wrapped(@inline.parse(text, style: :bold), width)
        in Blocks::Code(lines:) then code(lines, width)
        in Blocks::Quote(blocks:) then quote(blocks, width, depth)
        in Blocks::List(items:) then list(items, width, depth)
        in Blocks::Table then table(block, width).map { row(it) }
        in Blocks::Rule then [row(Glyph.string("─" * [width, 1].max, style: :dim))]
        end
      end

      def table(block, width)
        header = block.header.map { @inline.parse(it, style: :bold) }
        rows = block.rows.map { |cells| Array.new(header.size) { @inline.parse(cells[it].to_s) } }

        Layout::TableRenderer.new(header: header, rows: rows, alignments: block.alignments, width: width).render
      end

      def row(glyphs) = Row.new(glyphs: glyphs)

      def wrapped(glyphs, width) = Layout::Wrapper.wrap(glyphs, width).map { row(it) }

      def indent(rows, size) = prefix(rows, Glyph.string(" " * size))

      def prefix(rows, first, rest = first)
        rows.map.with_index { |item, index| item.with(glyphs: (index.zero? ? first : rest) + item.glyphs) }
      end

      def code(lines, width)
        size = [width - 2, 1].max

        rows = lines.flat_map do |line|
          pieces = line.empty? ? [""] : line.scan(/.{1,#{size}}/)
          pieces.map { row(Glyph.string(it, style: :code)) }
        end

        indent(rows, 2)
      end

      def quote(blocks, width, depth)
        rows = join(blocks.map { render_block(it, width - 2, depth) })
        prefix(rows, Glyph.string("│ ", style: :dim))
      end

      def list(items, width, depth)
        items.flat_map { list_item(it, width, depth) }
      end

      def list_item(item, width, depth)
        marker, blocks = marker_for(item, depth)
        size = marker.length
        groups = blocks.map { render_block(it, width - size, depth + 1) }
        body = compact?(blocks) ? groups.flatten(1) : join(groups)
        body = [Row.new] if body.empty?

        prefix(body, Glyph.string(marker), Glyph.string(" " * size))
      end

      def compact?(blocks) = blocks.drop(1).all? { it.is_a?(Blocks::List) }

      def marker_for(item, depth)
        first = item.blocks.first
        task = first.is_a?(Blocks::Paragraph) && TASKS.keys.find { first.text.start_with?(it) }
        return [TASKS[task], [first.with(text: first.text.delete_prefix(task)), *item.blocks.drop(1)]] if task

        bullet = item.marker.match?(/\d/) ? item.marker : BULLETS[depth % BULLETS.size]
        ["#{bullet} ", item.blocks]
      end
    end
  end
end
