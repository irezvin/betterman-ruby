module BMan
  module Markdown
    class Annotator
      CODE_SPAN = /(?<!`)(`+)(?!`)(.+?)(?<!`)\1(?!`)/m
      COMMENT = /<!--.*?-->/m
      ESCAPE = /\\[[:punct:]]/
      LINK = /(?<image>!)?#{InlineParser::BRACKETED}(?:#{InlineParser::DESTINATION}|\[(?<key>[^\[\]]*)\])?/
      EMPHASIS = [
        [/\*\*(?=\S).+?(?<=\S)\*\*/m, :bold],
        [/(?<!\w)__(?=\S).+?(?<=\S)__(?!\w)/m, :bold],
        [/(?<![*\w])\*(?=[^\s*]).+?(?<=[^\s*])\*(?!\*)/m, :italic],
        [/(?<!\w)_(?=[^\s_]).+?(?<=[^\s_])_(?!\w)/m, :italic]
      ].freeze
      MASK = "x"

      def initialize(resolver:, definitions: {})
        @resolver = resolver
        @definitions = definitions
      end

      def annotate(text, style: nil)
        glyphs = Layout::Glyph.string(text, style: style)
        unread = text.dup

        paint(glyphs, unread, CODE_SPAN, :code)
        paint(glyphs, unread, COMMENT, :dim)
        hide(unread, ESCAPE)
        link(glyphs, unread, text)
        EMPHASIS.each { |pattern, emphasis| emphasise(glyphs, unread, pattern, emphasis) }

        glyphs
      end

      private

      def each_match(text, pattern)
        text.to_enum(:scan, pattern).map { Regexp.last_match }
      end

      def paint(glyphs, unread, pattern, style)
        each_match(unread, pattern).each do |match|
          restyle(glyphs, span(match, 0), style: style)
          mask(unread, span(match, 0))
        end
      end

      def hide(unread, pattern)
        each_match(unread, pattern).each { mask(unread, span(it, 0)) }
      end

      def emphasise(glyphs, unread, pattern, emphasis)
        each_match(unread, pattern).each do |match|
          span(match, 0).each { glyphs[it] = glyphs[it].with(style: emphasis) if glyphs[it].style != :code }
        end
      end

      def link(glyphs, unread, text)
        each_match(unread, LINK).each do |match|
          label = span(match, :label)
          rest = label.end + 1...match.end(0)
          url = url_of(match, text)
          next unless url

          target = !match[:image] && @resolver.resolve(url)
          restyle(glyphs, label, link: target) if target
          restyle(glyphs, rest, style: :dim)
          mask(unread, rest)
        end
      end

      def url_of(match, text)
        return text[span(match, :url)].delete_prefix("<").delete_suffix(">") if match[:url]

        key = match[:key].to_s.empty? ? text[span(match, :label)] : text[span(match, :key)]
        @definitions[key.downcase]
      end

      def span(match, group) = match.begin(group)...match.end(group)

      def restyle(glyphs, range, **changes)
        range.each { glyphs[it] = glyphs[it].with(**changes) }
      end

      def mask(unread, range)
        unread[range] = unread[range].gsub(/[^\n]/, MASK)
      end
    end
  end
end
