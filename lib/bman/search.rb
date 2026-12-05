module BMan
  class Search
    Match = Data.define(:line, :columns)

    attr_reader :query, :matches, :index

    def initialize(document, query, origin: 0)
      @document = document
      @query = query
      @matches = find_matches
      @index = preferred_index(origin)
    end

    def current = index && matches[index]

    def found? = !matches.empty?

    def advance(step)
      @index = (index + step) % matches.size if found?
      current
    end

    def matches_on(line) = matches_by_line.fetch(line, [])

    def visible_nodes
      @visible_nodes ||= matches.flat_map { |match| @document.node_at(match.line).lineage }.to_set
    end

    private

    def pattern
      options = query.match?(/\p{Upper}/) ? 0 : Regexp::IGNORECASE
      Regexp.new(Regexp.escape(query), options)
    end

    def find_matches
      return [] if query.empty?

      regexp = pattern
      @document.lines.each_with_index.flat_map do |line, number|
        line.text.enum_for(:scan, regexp).map do
          Match.new(line: number, columns: Range.new(*Regexp.last_match.offset(0), true))
        end
      end
    end

    def matches_by_line
      @matches_by_line ||= matches.group_by(&:line)
    end

    def preferred_index(origin)
      return unless found?

      candidates = option_query? ? best_ranked_indices : matches.each_index.to_a
      candidates.find { |i| matches[i].line >= origin } || candidates.first
    end

    def option_query? = query.start_with?("-")

    def best_ranked_indices
      matches.each_index.group_by { |i| heading_rank(matches[i]) }.min_by(&:first).last
    end

    def heading_rank(match)
      node = @document.node_at(match.line)
      return 3 unless node.start_line == match.line && !node.root?

      title_start = @document.lines[match.line].text.index(node.title)
      offset = match.columns.begin - title_start
      return 3 if offset.negative? || offset >= node.title.length
      return 2 unless offset.zero?

      node.title[query.length].to_s.match?(/[\w-]/) ? 1 : 0
    end
  end
end
