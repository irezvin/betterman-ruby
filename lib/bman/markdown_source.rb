module BMan
  class MarkdownSource < FileSource
    EXTENSIONS = [".md", ".markdown", ".mdown", ".mkd"].freeze

    FRONT_MATTER = /\A---\n.*?\n---\n/m
    DEFINITION = /\A {0,3}\[(?<key>[^\]^]+)\]:[ \t]+<?(?<url>[^\s>]+)>?.*\z/

    private

    def render(source, width)
      text = source.gsub("\r\n", "\n").sub(FRONT_MATTER, "")
      definitions, body = text.lines(chomp: true).map { it.gsub("\t", "    ") }.partition { it.match?(DEFINITION) }
      resolver = Markdown::LinkResolver.new(directory: directory, own_arguments: @arguments)
      inline = Markdown::InlineParser.new(resolver: resolver, definitions: definition_table(definitions))

      Markdown::Renderer.new(inline: inline, width: width).render(Markdown::BlockParser.new(body).parse)
    end

    def definition_table(lines)
      lines.to_h { |line| DEFINITION.match(line).then { [it[:key].downcase, it[:url]] } }
    end
  end
end
