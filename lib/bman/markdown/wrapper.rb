module BMan
  module Markdown
    module Wrapper
      module_function

      def wrap(glyphs, width)
        glyphs.slice_after(&:newline?).flat_map do |paragraph|
          wrap_line(paragraph.reject(&:newline?), [width, 1].max)
        end
      end

      def wrap_line(glyphs, width)
        lines = [[]]

        words(glyphs).each do |gap, word|
          if lines.last.empty?
            lines.last.concat(word)
          elsif lines.last.size + gap.size + word.size <= width
            lines.last.concat(gap, word)
          else
            lines << word.dup
          end

          split_overflow(lines, width)
        end

        lines
      end

      def words(glyphs)
        gap = []

        glyphs.chunk_while { |a, b| a.space? == b.space? }.filter_map do |run|
          if run.first.space?
            gap = run.first(1)
            nil
          else
            [gap, run]
          end
        end
      end

      def split_overflow(lines, width)
        lines.push(lines.last.slice!(width..)) while lines.last.size > width
      end
    end
  end
end
