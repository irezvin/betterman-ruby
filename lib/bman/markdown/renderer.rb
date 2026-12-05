module BMan
  module Markdown
    class Renderer
      def initialize(inline:, annotator:, code:, width:)
        @inline = inline
        @annotator = annotator
        @code = code
        @width = [width, 1].max
      end

      def render(blocks)
        @code.prepare(blocks.grep(Blocks::Code))
        blocks.flat_map { render_block(it) }
      end

      private

      def render_block(block)
        case block
        in Blocks::Text(lines:) then annotated(lines)
        in Blocks::Verbatim(lines:, style:) then lines.flat_map { verbatim(it, style) }
        in Blocks::Heading then heading(block)
        in Blocks::Code then code(block)
        in Blocks::Table then table(block)
        end
      end

      def annotated(lines, style: nil)
        glyphs = @annotator.annotate(lines.join("\n"), style: style)
        glyphs.chunk_while { |a, _| !a.newline? }.flat_map { wrapped(it.reject(&:newline?)) }
      end

      def wrapped(glyphs) = LineWrapper.wrap(glyphs, @width).map { row(it) }

      def verbatim(line, style) = wrapped(Layout::Glyph.string(line, style: style))

      def row(glyphs) = Layout::Row.new(glyphs: glyphs)

      def heading(block)
        first, *rest = annotated(block.lines, style: :bold)
        text = @inline.parse(block.title).map(&:char).join.strip
        return [first, *rest] if text.empty?

        column = block.lines.first[/\A[ #]*/].length
        [first.with(heading: Layout::Title.new(level: block.level, text: text, indent: column)), *rest]
      end

      def code(block)
        body = @code.render(block, [@width - block.indent, 1].max)
        closing = block.closing ? verbatim(block.closing, :dim) : []

        [*verbatim(block.opening, :dim), *indent(body, block.indent), *closing]
      end

      def table(block)
        header = block.header.map { @inline.parse(it, style: :bold) }
        rows = block.rows.map { |cells| Array.new(header.size) { @inline.parse(cells[it].to_s) } }
        width = [@width - block.indent, 1].max
        drawn = Layout::TableRenderer.new(header: header, rows: rows, alignments: block.alignments, width: width).render

        indent(drawn.map { row(it) }, block.indent)
      end

      def indent(rows, size)
        rows.map { it.with(glyphs: Layout::Glyph.string(" " * size) + it.glyphs) }
      end
    end
  end
end
