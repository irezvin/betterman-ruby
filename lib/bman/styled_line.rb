module BMan
  class StyledLine
    OVERSTRIKE = /(?:_\x08)?(?:(.)\x08)*(.)/m
    SGR = /\e\[[0-9;]*m/

    attr_reader :text, :styles

    def self.parse(raw)
      text = +""
      styles = []

      raw.gsub(SGR, "").scan(OVERSTRIKE) do
        match = Regexp.last_match
        text << match[2]
        styles << style_of(match[0], match[2])
      end

      new(text.rstrip, styles)
    end

    def self.style_of(cluster, char)
      return nil if cluster == char
      return :underline if cluster.start_with?("_\b") && char != "_"

      :bold
    end
    private_class_method :style_of

    def initialize(text, styles = [])
      @text = text.freeze
      @styles = styles.first(text.length).freeze
    end

    def blank? = text.empty?

    def indent = text.index(/\S/) || 0

    def styled_at?(column) = !styles[column].nil?
  end
end
