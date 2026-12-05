module BMan
  module Markdown
    module Blocks
      Text = Data.define(:lines)
      Verbatim = Data.define(:lines, :style)
      Heading = Data.define(:level, :title, :lines)
      Code = Data.define(:opening, :lines, :closing, :language, :indent) do
        def initialize(lines:, opening: "", closing: nil, language: nil, indent: 0) = super
      end
      Table = Data.define(:header, :alignments, :rows, :indent)
    end
  end
end
