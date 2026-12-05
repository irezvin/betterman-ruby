module BMan
  module Source
    def self.for(arguments)
      markdown = arguments.size == 1 && MarkdownSource.markdown_name?(arguments.first)
      (markdown ? MarkdownSource : ManSource).new(arguments)
    end
  end
end
