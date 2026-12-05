module BMan
  class Reference < Data.define(:name, :section, :spans)
    Span = Data.define(:line, :columns)

    def label = "#{name}(#{section})"

    def arguments = [section, name]

    def line = spans.first.line

    def column = spans.first.columns.begin

    def overlaps?(line, columns)
      spans.any? { |span| span.line == line && span.columns.overlap?(columns) }
    end
  end
end
