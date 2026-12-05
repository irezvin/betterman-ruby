module BMan
  module Markdown
    class LinkResolver
      EXTERNAL = /\A[a-z][a-z0-9+.-]+:/i

      def initialize(path)
        @path = path
      end

      def resolve(url)
        return if url.match?(EXTERNAL)

        file, fragment = url.split("#", 2)
        target = file.to_s.empty? ? @path : File.expand_path(URI.decode_uri_component(file), File.dirname(@path))
        return unless MarkdownSource.markdown_file?(target)

        LinkTarget.new(arguments: [target], fragment: fragment)
      end
    end
  end
end
