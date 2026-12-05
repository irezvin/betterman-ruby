module BMan
  module Diff
    class LineComparison
      TOKEN = /\p{Alnum}+|\s+|./
      RELATED_LINES = 0.4
      RELATED_WORDS = 0.5
      MAX_LENGTH = 600

      attr_reader :old_changes, :new_changes

      def initialize(old, new)
        @old = old
        @new = new
        @old_changes = []
        @new_changes = []
        compare if comparable?
      end

      def related? = comparable? && similarity >= RELATED_LINES

      private

      def comparable? = [@old, @new].all? { it.length <= MAX_LENGTH }

      def similarity
        longest = [@old, @new].map { visible_count(it.chars) }.max
        return 1.0 if longest.zero?

        kept = @old.chars.reject.with_index { |_, column| @old_changes.include?(column) }
        visible_count(kept).fdiv(longest)
      end

      def visible_count(chars) = chars.count { !it.match?(/\s/) }

      def compare
        old_tokens = @old.scan(TOKEN)
        new_tokens = @new.scan(TOKEN)

        gaps(Sequence.matches(old_tokens, new_tokens), old_tokens.size, new_tokens.size).each do |old_gap, new_gap|
          compare_characters(columns(old_tokens, old_gap), columns(new_tokens, new_gap))
        end
      end

      def gaps(matches, old_size, new_size)
        [[-1, -1], *matches, [old_size, new_size]].each_cons(2).filter_map do |(a, b), (next_a, next_b)|
          gap = [(a + 1)...next_a, (b + 1)...next_b]
          gap unless gap.all?(&:none?)
        end
      end

      def columns(tokens, range)
        start = tokens.first(range.begin).sum(&:length)
        start...(start + tokens[range].sum(&:length))
      end

      def compare_characters(old_range, new_range)
        old = @old[old_range].chars
        new = @new[new_range].chars
        matches = Sequence.matches(old, new)
        matches = [] if matches.size < RELATED_WORDS * [old.size, new.size].max

        @old_changes.concat(old_range.to_a - matches.map { |a, _| a + old_range.begin })
        @new_changes.concat(new_range.to_a - matches.map { |_, b| b + new_range.begin })
      end
    end
  end
end
