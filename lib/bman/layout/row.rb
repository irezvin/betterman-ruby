module BMan
  module Layout
    Title = Data.define(:level, :text, :indent)

    Row = Data.define(:glyphs, :heading) do
      def initialize(glyphs: [], heading: nil) = super
    end
  end
end
