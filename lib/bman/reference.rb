module BMan
  class Reference < Data.define(:name, :label, :arguments, :spans, :fragment)
    Span = Data.define(:line, :columns)

    def initialize(fragment: nil, **attributes) = super(fragment: fragment, **attributes)

    def line = spans.first.line

    def column = spans.first.columns.begin

    def overlaps?(line, columns)
      spans.any? { |span| span.line == line && span.columns.overlap?(columns) }
    end
  end
end
