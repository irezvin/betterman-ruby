module BMan
  class MarkdownSource < FileSource
    EXTENSIONS = [".md", ".markdown", ".mdown", ".mkd"].freeze

    private

    def render(source, width)
      lines = source.gsub("\r\n", "\n").lines(chomp: true).map { it.gsub("\t", "    ") }

      renderer(definitions(lines), width).render(Markdown::BlockParser.new(lines).parse)
    end

    def renderer(definitions, width)
      links = { resolver: Markdown::LinkResolver.new(directory: directory, own_arguments: @arguments), definitions: definitions }
      files = Diff::FileFinder.new([directory, Dir.pwd])

      Markdown::Renderer.new(
        inline: Markdown::InlineParser.new(**links),
        annotator: Markdown::Annotator.new(**links),
        code: Markdown::CodeRenderer.new(files: files, syntax: Syntax::Pygments.shared),
        width: width
      )
    end

    def definitions(lines)
      lines.filter_map { Markdown::BlockParser::DEFINITION.match(it) }
           .to_h { [it[:key].downcase, it[:url]] }
    end
  end
end
