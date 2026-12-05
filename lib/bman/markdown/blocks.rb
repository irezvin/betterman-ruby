module BMan
  module Markdown
    module Blocks
      Heading = Data.define(:level, :text)
      Paragraph = Data.define(:text)
      Code = Data.define(:lines)
      Quote = Data.define(:blocks)
      List = Data.define(:items)
      ListItem = Data.define(:marker, :blocks)
      Table = Data.define(:header, :alignments, :rows)
      Rule = Data.define
    end
  end
end
