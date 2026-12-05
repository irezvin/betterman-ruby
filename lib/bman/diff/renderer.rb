module BMan
  module Diff
    class Renderer
      STYLES = { heading: :bold, added: :added, removed: :removed, meta: :dim, no_newline: :dim, plain: nil }.freeze
      CHANGE_STYLES = { added: :added_change, removed: :removed_change }.freeze

      def initialize(width:, files:)
        @width = [width, 1].max
        @files = files
      end

      def render(lines)
        lines.flat_map { rows_for(it) }
      end

      private

      def rows_for(line)
        glyphs = glyphs_for(line)
        pieces = glyphs.empty? ? [[]] : glyphs.each_slice(@width).to_a
        first, *rest = pieces.map { Layout::Row.new(glyphs: it) }
        return [first, *rest] unless line.title

        level, text = line.title
        [first.with(heading: Layout::Title.new(level: level, text: text, indent: 0)), *rest]
      end

      def glyphs_for(line)
        glyphs = Layout::Glyph.string(line.text, style: STYLES.fetch(line.kind))
        line.changes.each { glyphs[it] = glyphs[it].with(style: CHANGE_STYLES.fetch(line.kind)) }
        link = line.path && @files.target(line.path)
        link ? link_path(glyphs, line.text, line.path, link) : glyphs
      end

      def link_path(glyphs, text, path, link)
        start = text.rindex(path)
        return glyphs unless start

        glyphs.map.with_index do |glyph, column|
          column.between?(start, start + path.length - 1) ? glyph.with(link: link) : glyph
        end
      end
    end
  end
end
