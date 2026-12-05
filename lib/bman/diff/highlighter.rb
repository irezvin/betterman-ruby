module BMan
  module Diff
    class Highlighter
      LOOKAHEAD = 8
      MARKER = 1

      def highlight(lines)
        lines.chunk_while { |a, b| changed?(a) && changed?(b) }.flat_map { highlight_block(it) }
      end

      private

      def changed?(line) = [:added, :removed, :no_newline].include?(line.kind)

      def highlight_block(block)
        marked = block.dup
        added = block.each_index.select { block[it].kind == :added }

        block.each_index.select { block[it].kind == :removed }.each do |removed|
          partner, comparison = find_partner(block, removed, added.first(LOOKAHEAD))
          next unless partner

          marked[removed] = mark(block[removed], comparison.old_changes)
          marked[partner] = mark(block[partner], comparison.new_changes)
          added = added.drop_while { it <= partner }
        end

        marked
      end

      def find_partner(block, removed, candidates)
        candidates.each do |candidate|
          comparison = LineComparison.new(body(block[removed]), body(block[candidate]))
          return [candidate, comparison] if comparison.related?
        end

        nil
      end

      def body(line) = line.text[MARKER..]

      def mark(line, columns) = line.with(changes: columns.map { it + MARKER })
    end
  end
end
