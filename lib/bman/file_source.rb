module BMan
  class FileSource
    def self.claims?(name) = self::EXTENSIONS.include?(File.extname(name).downcase)

    def self.handles?(arguments) = arguments.size == 1 && claims?(arguments.first)

    def self.normalize(arguments) = [File.expand_path(arguments.first)]

    def initialize(arguments, text: nil)
      @arguments = arguments
      @text = text
    end

    def load(width)
      Layout::DocumentBuilder.new(title).build(render(@text || read, width))
    end

    private

    def piped? = !@text.nil?

    def path = piped? ? nil : File.expand_path(@arguments.first)

    def directory = piped? ? Dir.pwd : File.dirname(path)

    def title = piped? ? "stdin" : File.basename(path)

    def read
      File.read(path, encoding: Encoding::UTF_8).scrub
    rescue SystemCallError => error
      raise Error, error.message
    end
  end
end
