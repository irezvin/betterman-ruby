module BMan
  module Markdown
    class InlineParser
      Glyph = Layout::Glyph

      BRACKETED = /\[(?<label>(?:\\.|[^\[\]]|\[(?:\\.|[^\[\]])*\])*)\]/
      DESTINATION = /\(\s*(?<url><[^>]*>|(?:[^()\s]|\([^()\s]*\))*)(?:\s+(?:"[^"]*"|'[^']*'))?\s*\)/
      HTML_TAG = %r{</?(?:a|b|br|center|details|div|em|h[1-6]|i|img|kbd|p|span|strong|sub|sup|summary)\b[^>]*>}i
      ENTITIES = { "amp" => "&", "lt" => "<", "gt" => ">", "quot" => "\"", "nbsp" => " " }.freeze
      EMPHASIS = [
        [/\*\*(?=\S)(.+?)(?<=\S)\*\*/, :bold],
        [/__(?=\S)(.+?)(?<=\S)__(?!\w)/, :bold],
        [/~~(?=\S)(.+?)(?<=\S)~~/, nil],
        [/\*(?=[^\s*])(.+?)(?<=[^\s*])\*/, :italic],
        [/_(?=[^\s_])(.+?)(?<=[^\s_])_(?!\w)/, :italic]
      ].freeze

      def initialize(resolver:, definitions: {})
        @resolver = resolver
        @definitions = definitions
      end

      def parse(text, style: nil, link: nil)
        scanner = StringScanner.new(text)
        glyphs = []
        glyphs.concat(next_glyphs(scanner, glyphs.last, style, link)) until scanner.eos?
        glyphs
      end

      private

      def next_glyphs(scanner, previous, style, link)
        escaped(scanner, style, link) ||
          code_span(scanner, link) ||
          image(scanner, style, link) ||
          linked(scanner, style, link) ||
          autolink(scanner, style) ||
          html(scanner, style, link) ||
          emphasis(scanner, previous, style, link) ||
          plain(scanner, style, link)
      end

      def plain(scanner, style, link)
        Glyph.string(scanner.scan(/[^\\`!\[<*_~&]+/) || scanner.getch, style: style, link: link)
      end

      def escaped(scanner, style, link)
        Glyph.string(scanner[1], style: style, link: link) if scanner.scan(/\\([[:punct:]])/)
      end

      def code_span(scanner, link)
        return unless scanner.scan(/(`+)(.+?)(?<!`)\1(?!`)/m)

        Glyph.string(scanner[2].tr("\n", " ").sub(/\A (.*) \z/, "\\1"), style: :code, link: link)
      end

      def image(scanner, style, link)
        start = scanner.pos
        return unless scanner.skip(/!(?=\[)/)

        if scanner.scan(BRACKETED)
          label = scanner[:label]
          return Glyph.string("[image: #{label}]", style: style, link: link) if scanner.skip(DESTINATION)
        end

        scanner.pos = start
        nil
      end

      def linked(scanner, style, link)
        start = scanner.pos
        return unless scanner.scan(BRACKETED)

        label = scanner[:label]
        url = destination(scanner, label)
        return link_glyphs(label, url, style) if url

        scanner.pos = start
        scanner.getch
        Glyph.string("[", style: style, link: link)
      end

      def destination(scanner, label)
        return scanner[:url].delete_prefix("<").delete_suffix(">") if scanner.scan(DESTINATION)

        key = scanner.scan(BRACKETED) && !scanner[:label].empty? ? scanner[:label] : label
        @definitions[key.downcase]
      end

      def link_glyphs(label, url, style)
        target = @resolver.resolve(url)
        return parse(label, style: style, link: target) if target

        glyphs = parse(label, style: style)
        return glyphs if url.empty? || url == label

        glyphs + Glyph.string(" (#{url})", style: :dim)
      end

      def autolink(scanner, style)
        Glyph.string(scanner[1], style: style) if scanner.scan(/<((?:https?|mailto):[^>\s]+)>/)
      end

      def html(scanner, style, link)
        return [] if scanner.skip(/<!--.*?-->/m) || scanner.skip(HTML_TAG)

        Glyph.string(ENTITIES.fetch(scanner[1]), style: style, link: link) if scanner.scan(/&(amp|lt|gt|quot|nbsp);/)
      end

      def emphasis(scanner, previous, style, link)
        unless inside_word?(scanner, previous)
          EMPHASIS.each do |pattern, emphasis|
            return parse(scanner[1], style: emphasis || style, link: link) if scanner.scan(pattern)
          end
        end

        run = scanner.scan(/\*+|_+|~+/)
        Glyph.string(run, style: style, link: link) if run
      end

      def inside_word?(scanner, previous)
        scanner.peek(1) == "_" && !!previous&.char&.match?(/\w/)
      end
    end
  end
end
