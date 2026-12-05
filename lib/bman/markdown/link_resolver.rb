module BMan
  module Markdown
    class LinkResolver
      EXTERNAL = /\A[a-z][a-z0-9+.-]+:/i

      def initialize(directory:, own_arguments:)
        @directory = directory
        @own_arguments = own_arguments
      end

      def resolve(url)
        return if url.match?(EXTERNAL)

        file, fragment = url.split("#", 2)
        arguments = file.to_s.empty? ? @own_arguments : other_page(file)
        Layout::LinkTarget.new(arguments: arguments, fragment: fragment) if arguments
      end

      private

      def other_page(file)
        path = File.expand_path(URI.decode_uri_component(file), @directory)
        [path] if Source.openable?(path)
      end
    end
  end
end
