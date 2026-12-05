module BMan
  module Markdown
    class CodeRenderer
      DIFF_LANGUAGES = ["diff", "patch", "udiff"].freeze
      BELOW_ANY_HEADING = 7

      def initialize(files:, syntax:)
        @files = files
        @syntax = syntax
      end

      def prepare(blocks)
        @syntax.prepare(blocks.filter_map { request(it) if highlightable?(it) })
      end

      def render(block, width)
        diff?(block) ? diff(block, width) : listing(block, width)
      end

      private

      def diff?(block) = DIFF_LANGUAGES.include?(block.language)

      def highlightable?(block) = block.language && !diff?(block)

      def request(block) = [block.language, block.lines.join("\n")]

      def diff(block, width)
        parsed = Diff::Parser.new(block.lines, fragment: true).parse
        changes = Diff::Highlighter.new.highlight(parsed).map { outline_changes_only(it) }

        Diff::Renderer.new(width: width, files: @files).render(changes)
      end

      def outline_changes_only(line)
        return line unless line.title

        level, text = line.title
        line.with(title: level == Diff::Parser::HUNK_LEVEL ? [BELOW_ANY_HEADING, text] : nil)
      end

      def listing(block, width)
        coloured(block).flat_map do |glyphs|
          pieces = glyphs.empty? ? [[]] : glyphs.each_slice(width).to_a
          pieces.map { Layout::Row.new(glyphs: it) }
        end
      end

      def coloured(block)
        highlighted = highlightable?(block) && @syntax.highlight(*request(block))
        highlighted || block.lines.map { Layout::Glyph.string(it, style: :code) }
      end
    end
  end
end
