module BMan
  module UI
    class Hints
      RESERVED = ["q", "Q"].freeze
      POOL = ([*"a".."z", *"A".."Z", *"1".."9", "0"] - RESERVED).freeze
      Spot = Data.define(:line, :column, :letter)

      def initialize(references, lines:, visible:)
        @lines = lines
        @visible = visible
        @targets = {}
        @spots = {}
        assign(references)
      end

      def reference_for(letter) = @targets[letter]

      def spots_on(line) = @spots.values.select { |spot| spot.line == line }

      private

      def assign(references)
        claim_free(references, method(:initials))
        claim_free(references, method(:name_letters))
        unlabelled(references).each { |reference| claim_by_reshuffling(reference) }
        claim_free(references, method(:outside_letters))
      end

      def unlabelled(references) = references.reject { |reference| @spots.key?(reference) }

      def claim_free(references, candidates)
        unlabelled(references).each do |reference|
          spot = candidates.call(reference).find { |candidate| available?(candidate.letter) }
          claim(reference, spot) if spot
        end
      end

      def claim_by_reshuffling(reference, visited = Set.new)
        free_first = name_letters(reference).partition { |spot| available?(spot.letter) }.flatten

        free_first.any? do |spot|
          next false if RESERVED.include?(spot.letter) || !visited.add?(spot.letter)

          holder = @targets[spot.letter]
          next false if holder && !claim_by_reshuffling(holder, visited)

          claim(reference, spot)
          true
        end
      end

      def available?(letter) = !RESERVED.include?(letter) && !@targets.key?(letter)

      def claim(reference, spot)
        @targets[spot.letter] = reference
        @spots[reference] = spot
      end

      def initials(reference)
        words(reference).map(&:first)
      end

      def name_letters(reference)
        words(reference).flatten
      end

      def outside_letters(reference)
        column = free_column(reference)
        return [] unless column

        POOL.map { |letter| Spot.new(line: reference.line, column: column, letter: letter) }
      end

      def words(reference)
        words = name_spots(reference)
                .chunk { |spot| spot.letter.match?(/[a-z0-9]/i) || :_separator }
                .map(&:last)

        words.rotate(1).map { |word| word.select { |spot| @visible.cover?(spot.line) } }.reject(&:empty?)
      end

      def name_spots(reference)
        cells = reference.spans.flat_map { |span| span.columns.map { |column| [span.line, column] } }

        reference.name.chars.zip(cells).map do |letter, (line, column)|
          Spot.new(line: line, column: column, letter: letter)
        end
      end

      def free_column(reference)
        text = @lines[reference.line].text
        columns = reference.spans.first.columns
        return columns.begin - 1 if columns.begin.positive? && text[columns.begin - 1] == " "
        columns.end if [nil, " "].include?(text[columns.end])
      end
    end
  end
end
