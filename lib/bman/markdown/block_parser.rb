module BMan
  module Markdown
    class BlockParser
      FENCE = /\A(?<indent> *)(?<fence>`{3,}|~{3,})[ {.]*(?<language>[^\s{},`]*)/
      HEADING = /\A {0,3}(?<marks>\#{1,6})(?:[ \t]+(?<text>.*?))??(?:[ \t]+#+)?[ \t]*\z/
      SETEXT = /\A {0,3}(?<mark>=+|-+)[ \t]*\z/
      RULE = /\A {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*\z/
      QUOTE = /\A {0,3}> ?/
      LIST_MARKER = /\A *(?:[-*+]|\d{1,9}[.)])(?: +|\z)/
      DEFINITION = /\A {0,3}\[(?<key>[^\]^]+)\]:[ \t]+<?(?<url>[^\s>]+)>?.*\z/
      INDENTED_CODE = /\A {4}/
      TABLE_DELIMITER = /\A *\|? *:?-+:? *(?:\| *:?-+:? *)*\|? *\z/
      COMMENT_START = /\A {0,3}<!--/
      FRONT_MATTER_EDGE = /\A---[ \t]*\z/
      CELL_SEPARATOR = /(?<!\\)\|/

      def initialize(lines)
        @lines = lines
        @index = 0
        @in_list = false
      end

      def parse
        blocks = front_matter
        blocks << next_block while line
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

      def front_matter
        return [] unless line&.match?(FRONT_MATTER_EDGE)

        closing = @lines.drop(1).index { it.match?(FRONT_MATTER_EDGE) }
        return [] unless closing

        @index = closing + 2
        [verbatim(@lines.first(@index), :dim)]
      end

      def next_block
        return verbatim([advance]) if blank?(line)
        return indented_code if line.match?(INDENTED_CODE) && !@in_list

        track_list

        case line
        when COMMENT_START then comment
        when FENCE then fenced_code(Regexp.last_match)
        when HEADING then heading(Regexp.last_match)
        when RULE, DEFINITION then verbatim([advance], :dim)
        else table_start? ? table : paragraph
        end
      end

      def blank?(text) = text.strip.empty?

      def track_list
        if line.match?(LIST_MARKER)
          @in_list = true
        elsif !line.start_with?(" ")
          @in_list = false
        end
      end

      def verbatim(lines, style = nil) = Blocks::Verbatim.new(lines: lines, style: style)

      def comment
        body = [advance]
        body << advance until body.last.include?("-->") || line.nil?
        verbatim(body, :dim)
      end

      def indented_code
        body = []
        body << advance while line && (line.match?(INDENTED_CODE) || blank_inside_code?)
        verbatim(body, :code)
      end

      def blank_inside_code? = blank?(line) && following&.match?(INDENTED_CODE)

      def fenced_code(match)
        closing = /\A *#{match[:fence][0]}{#{match[:fence].length},}\s*\z/
        indent = match[:indent].length
        language = match[:language].downcase
        opening = advance
        body = []
        body << without_indent(advance, indent) until line.nil? || line.match?(closing)

        Blocks::Code.new(
          opening: opening, lines: body, closing: advance, indent: indent,
          language: language.empty? ? nil : language
        )
      end

      def without_indent(text, width) = text[[text[/\A */].length, width].min..]

      def heading(match)
        Blocks::Heading.new(level: match[:marks].length, title: match[:text].to_s, lines: [advance])
      end

      def paragraph
        body = [advance]

        while line && !blank?(line)
          return setext_heading(body) if underlines?(body)
          break if starts_block? || table_start?

          body << advance
        end

        Blocks::Text.new(lines: body)
      end

      def underlines?(body)
        line.match?(SETEXT) && !body.first.match?(LIST_MARKER) && !body.first.match?(QUOTE)
      end

      def setext_heading(body)
        level = line.strip.start_with?("=") ? 1 : 2
        Blocks::Heading.new(level: level, title: body.map(&:strip).join(" "), lines: [*body, advance])
      end

      def starts_block?
        [FENCE, HEADING, RULE, QUOTE, LIST_MARKER, COMMENT_START].any? { line.match?(it) }
      end

      def table_start?
        line.include?("|") && following&.match?(TABLE_DELIMITER) && following.include?("-") &&
          cells(line).size == cells(following).size
      end

      def table
        indent = line[/\A */].length
        header = cells(advance)
        alignments = cells(advance).map { alignment(it) }
        rows = []
        rows << cells(advance) while line && line.include?("|") && !blank?(line)

        Blocks::Table.new(header: header, alignments: alignments, rows: rows, indent: indent)
      end

      def cells(text)
        inner = text.strip.delete_prefix("|").sub(/(?<!\\)\|\z/, "")
        inner.split(CELL_SEPARATOR, -1).map { it.strip.gsub("\\|", "|") }
      end

      def alignment(cell)
        return :center if cell.start_with?(":") && cell.end_with?(":")

        cell.end_with?(":") ? :right : :left
      end
    end
  end
end
