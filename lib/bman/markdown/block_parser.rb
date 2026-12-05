module BMan
  module Markdown
    class BlockParser
      FENCE = /\A(?<indent> {0,3})(?<fence>`{3,}|~{3,})/
      HEADING = /\A {0,3}(?<marks>\#{1,6})(?:[ \t]+(?<text>.*?))??(?:[ \t]+#+)?[ \t]*\z/
      SETEXT = /\A {0,3}(?<mark>=+|-+)[ \t]*\z/
      RULE = /\A {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*\z/
      QUOTE = /\A {0,3}> ?/
      LIST_MARKER = /\A(?<indent> *)(?<marker>[-*+]|\d{1,9}[.)])(?<space> +|\z)/
      INDENTED_CODE = /\A {4}/
      TABLE_DELIMITER = /\A *\|? *:?-+:? *(?:\| *:?-+:? *)*\|? *\z/
      COMMENT_START = /\A {0,3}<!--/
      CELL_SEPARATOR = /(?<!\\)\|/

      def initialize(lines)
        @lines = lines
        @index = 0
      end

      def parse
        blocks = []

        while @index < @lines.size
          block = next_block
          blocks << block if block
        end

        blocks
      end

      private

      def line = @lines[@index]

      def following = @lines[@index + 1]

      def advance
        current = line
        @index += 1
        current
      end

      def next_block
        case line
        when /\A\s*\z/ then skip
        when COMMENT_START then skip_comment
        when FENCE then fenced_code(Regexp.last_match)
        when HEADING then heading(Regexp.last_match)
        when RULE then rule
        when QUOTE then quote
        when LIST_MARKER then list
        when INDENTED_CODE then indented_code
        else table_start? ? table : paragraph
        end
      end

      def skip
        advance
        nil
      end

      def skip_comment
        advance until line.nil? || line.include?("-->")
        skip
      end

      def fenced_code(opening)
        closing = /\A {0,3}#{opening[:fence][0]}{#{opening[:fence].length},}\s*\z/
        advance
        body = []
        body << advance.delete_prefix(opening[:indent]) until line.nil? || line.match?(closing)
        advance
        Blocks::Code.new(lines: body)
      end

      def heading(match)
        advance
        Blocks::Heading.new(level: match[:marks].length, text: match[:text].to_s)
      end

      def rule
        advance
        Blocks::Rule.new
      end

      def quote
        body = []
        body << advance.sub(QUOTE, "") while line && (line.match?(QUOTE) || lazy_continuation?(body))
        Blocks::Quote.new(blocks: BlockParser.new(body).parse)
      end

      def lazy_continuation?(body)
        !body.empty? && !body.last.strip.empty? && !line.strip.empty? && !starts_block?
      end

      def indented_code
        body = []
        body << advance.sub(INDENTED_CODE, "") while line && (line.match?(INDENTED_CODE) || blank_inside_code?)
        body.pop while body.last&.strip&.empty?
        Blocks::Code.new(lines: body)
      end

      def blank_inside_code? = line.strip.empty? && following&.match?(INDENTED_CODE)

      def list
        indent = line[LIST_MARKER, :indent].length
        ordered = ordered_marker?(line)
        items = []
        items << list_item while sibling_item?(indent, ordered)
        Blocks::List.new(items: items)
      end

      def sibling_item?(indent, ordered)
        skip_blank_lines_between_items(indent)
        match = line && LIST_MARKER.match(line)
        !!match && !line.match?(RULE) && match[:indent].length == indent && ordered_marker?(line) == ordered
      end

      def skip_blank_lines_between_items(indent)
        return unless line&.strip&.empty?

        ahead = @index
        ahead += 1 while @lines[ahead]&.strip&.empty?
        @index = ahead if @lines[ahead]&.[](LIST_MARKER, :indent)&.length == indent
      end

      def ordered_marker?(text) = text[LIST_MARKER, :marker].match?(/\d/)

      def list_item
        match = LIST_MARKER.match(advance)
        marker_indent = match[:indent].length
        content_indent = match.end(0)
        body = [match.post_match]
        body << strip_indent(advance, content_indent) while line && belongs_to_item?(marker_indent, body)
        Blocks::ListItem.new(marker: match[:marker], blocks: BlockParser.new(body).parse)
      end

      def belongs_to_item?(marker_indent, body)
        return indented_after_blanks?(marker_indent) if line.strip.empty?
        return true if indentation(line) >= marker_indent + 2

        lazy_continuation?(body)
      end

      def indented_after_blanks?(marker_indent)
        text = @lines[@index..].find { |candidate| !candidate.strip.empty? }
        !!text && indentation(text) >= marker_indent + 2
      end

      def strip_indent(text, width) = text[[indentation(text), width].min..]

      def indentation(text) = text[/\A */].length

      def table_start?
        line.include?("|") && following&.match?(TABLE_DELIMITER) && following.include?("-") &&
          cells(line).size == cells(following).size
      end

      def table
        header = cells(advance)
        alignments = cells(advance).map { |cell| alignment(cell) }
        rows = []
        rows << cells(advance) while line && line.include?("|") && !line.strip.empty?
        Blocks::Table.new(header: header, alignments: alignments, rows: rows)
      end

      def cells(text)
        inner = text.strip.delete_prefix("|").sub(/(?<!\\)\|\z/, "")
        inner.split(CELL_SEPARATOR, -1).map { |cell| cell.strip.gsub("\\|", "|") }
      end

      def alignment(cell)
        return :center if cell.start_with?(":") && cell.end_with?(":")

        cell.end_with?(":") ? :right : :left
      end

      def paragraph
        body = [advance]

        while line && !line.strip.empty?
          return setext_heading(body) if line.match?(SETEXT)
          break if starts_block? || table_start?

          body << advance
        end

        Blocks::Paragraph.new(text: join(body))
      end

      def setext_heading(body)
        level = advance.strip.start_with?("=") ? 1 : 2
        Blocks::Heading.new(level: level, text: body.map(&:strip).join(" "))
      end

      def starts_block?
        [FENCE, HEADING, RULE, QUOTE, LIST_MARKER, COMMENT_START].any? { |pattern| line.match?(pattern) }
      end

      def join(body)
        body.map { |text| text.match?(/(?: {2}|\\)\z/) ? "#{text.sub(/\\\z/, "").strip}\n" : "#{text.strip} " }
            .join.strip
      end
    end
  end
end
