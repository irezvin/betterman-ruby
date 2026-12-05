module BMan
  class MarkdownSource
    EXTENSIONS = [".md", ".markdown", ".mdown", ".mkd"].freeze

    def self.markdown_name?(name) = EXTENSIONS.include?(File.extname(name).downcase)

    def self.markdown_file?(path) = markdown_name?(path) && File.file?(path)

    def initialize(arguments)
      @path = File.expand_path(arguments.first)
    end

    def load(width)
      Markdown::DocumentBuilder.new(@path, width).build(read)
    end

    private

    def read
      File.read(@path, encoding: Encoding::UTF_8).scrub
    rescue SystemCallError => error
      raise Error, error.message
    end
  end
end
