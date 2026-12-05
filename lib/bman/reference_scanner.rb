module BMan
  class ReferenceScanner
    REFERENCE = /(?<![\w.:+@-])(?<name>\w[\w.:+@-]*)\((?<section>[1-9][a-z]{0,5}|[nl])\)/
    SPLIT_NAME = /(?<![\w.:+@-])\w[\w.:+@-]*-\z/

    def initialize(lines)
      @lines = lines
    end

    def scan
      @lines.each_index.flat_map { |number| references_ending_on(number) }
            .sort_by { |reference| [reference.line, reference.column] }
    end

    private

    def references_ending_on(number)
      @lines[number].text.enum_for(:scan, REFERENCE).map do
        build(number, Regexp.last_match)
      end
    end

    def build(number, match)
      span = Reference::Span.new(line: number, columns: match.begin(0)...match.end(0))
      head = split_head(number, match.begin(0))
      return reference(match[:name], match[:section], [span]) unless head

      head_span = Reference::Span.new(line: number - 1, columns: head.begin(0)...head.end(0))
      reference(head[0] + match[:name], match[:section], [head_span, span])
    end

    def reference(name, section, spans)
      Reference.new(name: name, label: "#{name}(#{section})", arguments: [section, name], spans: spans)
    end

    def split_head(number, column)
      return unless number.positive? && column == @lines[number].indent

      SPLIT_NAME.match(@lines[number - 1].text)
    end
  end
end
