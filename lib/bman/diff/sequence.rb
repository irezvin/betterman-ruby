module BMan
  module Diff
    module Sequence
      module_function

      def matches(old, new)
        head = common_length(old, new)
        tail = common_length(old.drop(head).reverse, new.drop(head).reverse)
        middle = longest_common(old[head...(old.size - tail)], new[head...(new.size - tail)])

        [
          *Array.new(head) { [it, it] },
          *middle.map { |a, b| [a + head, b + head] },
          *Array.new(tail) { [old.size - tail + it, new.size - tail + it] }
        ]
      end

      def common_length(old, new)
        old.zip(new).take_while { |a, b| a == b }.size
      end

      def longest_common(old, new)
        lengths = suffix_lengths(old, new)
        pairs = []
        a = b = 0

        while a < old.size && b < new.size
          if old[a] == new[b]
            pairs << [a, b]
            a += 1
            b += 1
          elsif lengths[a + 1][b] >= lengths[a][b + 1]
            a += 1
          else
            b += 1
          end
        end

        pairs
      end

      def suffix_lengths(old, new)
        lengths = Array.new(old.size + 1) { Array.new(new.size + 1, 0) }

        (old.size - 1).downto(0) do |a|
          (new.size - 1).downto(0) do |b|
            lengths[a][b] = old[a] == new[b] ? lengths[a + 1][b + 1] + 1 : [lengths[a + 1][b], lengths[a][b + 1]].max
          end
        end

        lengths
      end
    end
  end
end
