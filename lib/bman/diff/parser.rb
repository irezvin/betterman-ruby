module BMan
  module Diff
    class Parser
      Line = Data.define(:text, :kind, :title, :path, :changes) do
        def initialize(text:, kind: :plain, title: nil, path: nil, changes: []) = super
      end

      COMMIT = /\A(?:commit|From) (?<hash>\h{7,40})\b/
      GIT_FILE = %r{\Adiff --git "?a/.*?"? "?b/(?<path>.*?)"?\z}
      OLD_FILE = /\A--- (?<path>[^\t]+)/
      NEW_FILE = /\A\+\+\+ (?<path>[^\t]+)/
      HUNK = /\A@@ -(?<old_start>\d+)(?:,(?<old>\d+))? \+(?<start>\d+)(?:,(?<new>\d+))? @@/
      COMBINED_HUNK = /\A@@@+ -(?<old_start>\d+).*?\+(?<start>\d+)(?:,\d+)? @@@+/
      FILE_HEADER = /\A(?:index |new file|deleted file|old mode|new mode|similarity |rename |copy |Binary |--- |\+\+\+ )/
      SUBJECT = /\A(?:Subject: (?:\[[^\]]*\] )?| {4})(?<subject>\S.*)/

      NOTHING = "/dev/null"
      CREATION = /\A(?:new file mode |--- \/dev\/null)/
      DELETION = /\A(?:deleted file mode |\+\+\+ \/dev\/null)/

      TAB_WIDTH = 4
      COMMIT_LEVEL = 1
      FILE_LEVEL = 2
      HUNK_LEVEL = 3

      def initialize(lines, fragment: false)
        @lines = lines
        @fragment = fragment
        @index = 0
        @in_file_header = false
        @grouped_by_commit = lines.grep(COMMIT).size > 1
      end

      def parse
        parsed = []
        parsed.concat(next_lines) while @index < @lines.size
        parsed
      end

      private

      def line = @lines[@index]

      def advance
        current = line
        @index += 1
        current
      end

      def next_lines
        case line
        when COMMIT then [commit(Regexp.last_match)]
        when GIT_FILE then [git_file(Regexp.last_match)]
        when HUNK then hunk(Regexp.last_match)
        when COMBINED_HUNK then combined_hunk(Regexp.last_match)
        else plain_file_start? ? [plain_file] : [other]
        end
      end

      def commit(match)
        @in_file_header = false
        return Line.new(text: advance) unless @grouped_by_commit

        title = [match[:hash][0, 8], subject].compact.join(" ")
        Line.new(text: advance, kind: :heading, title: [COMMIT_LEVEL, title])
      end

      def subject
        @lines.drop(@index + 1).lazy
              .take_while { !it.match?(COMMIT) && !it.match?(GIT_FILE) }
              .filter_map { it[SUBJECT, :subject] }
              .first
      end

      def git_file(match)
        @in_file_header = true
        header = following_header_lines
        file_heading(match[:path], created: header.grep(CREATION).any?, deleted: header.grep(DELETION).any?)
      end

      def following_header_lines
        (@index + 1...@lines.size).lazy.map { @lines[it] }.take_while { it.match?(FILE_HEADER) }.to_a
      end

      def file_heading(path, created:, deleted:)
        mark = if created then "+ "
               elsif deleted then "- "
               end

        Line.new(text: advance, kind: :heading, title: [FILE_LEVEL, "#{mark}#{path}"], path: path)
      end

      def plain_file_start?
        !@in_file_header && line.match?(OLD_FILE) && @lines[@index + 1]&.match?(NEW_FILE)
      end

      def plain_file
        @in_file_header = true
        old = line[OLD_FILE, :path].strip
        new = @lines[@index + 1][NEW_FILE, :path].strip
        path = (new == NOTHING ? old : new).sub(%r{\A[ab]/}, "")
        file_heading(path, created: old == NOTHING, deleted: new == NOTHING)
      end

      def other
        return Line.new(text: advance, kind: :meta) if @in_file_header && line.match?(FILE_HEADER)

        @fragment ? content_line(kind_of(line[0])) : Line.new(text: advance)
      end

      def hunk(match)
        header = advance
        remaining = { old: (match[:old] || 1).to_i, new: (match[:new] || 1).to_i }
        body = []

        while line && !line.match?(HUNK) && (remaining.values.any?(&:positive?) || line.start_with?("\\"))
          body << changed_line(remaining)
        end

        [hunk_heading(header, match, body), *body]
      end

      def hunk_heading(header, match, body)
        @in_file_header = false
        sizes = [size_of(body, :added, "+"), size_of(body, :removed, "-")].compact
        title = "#{first_changed_line(match, body)}: #{sizes.join(" ")}"
        Line.new(text: header, kind: :heading, title: [HUNK_LEVEL, title])
      end

      def first_changed_line(match, body)
        start = match[:start].to_i
        return match[:old_start].to_i if start.zero?

        start + body.take_while { it.kind == :plain }.size
      end

      def size_of(body, kind, sign)
        count = body.count { it.kind == kind }
        "#{sign}#{count}" if count.positive?
      end

      def changed_line(remaining)
        kind = kind_of(line[0])
        remaining[:old] -= 1 if [:removed, :plain].include?(kind)
        remaining[:new] -= 1 if [:added, :plain].include?(kind)
        content_line(kind)
      end

      def combined_hunk(match)
        header = advance
        body = []

        while line&.match?(/\A[ +\-\\]/)
          marks = line[0, 2]
          kind = marks.include?("+") ? :added : marks.include?("-") ? :removed : :plain
          body << content_line(kind)
        end

        [hunk_heading(header, match, body), *body]
      end

      def kind_of(mark)
        case mark
        when "+" then :added
        when "-" then :removed
        when "\\" then :no_newline
        else :plain
        end
      end

      def content_line(kind) = Line.new(text: expand_tabs(advance), kind: kind)

      def expand_tabs(text)
        marker = text[0].to_s
        pieces = text[1..].to_s.split("\t", -1)

        marker + pieces.drop(1).reduce(pieces.first.to_s) do |expanded, piece|
          expanded + " " * (TAB_WIDTH - expanded.length % TAB_WIDTH) + piece
        end
      end
    end
  end
end
