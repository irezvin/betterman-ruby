module BMan
  module Source
    FORMATS = { "markdown" => MarkdownSource, "diff" => DiffSource }.freeze
    STDIN = ["-"].freeze

    module_function

    def class_for(arguments)
      FORMATS.values.find { it.handles?(arguments) } || ManSource
    end

    def for(arguments) = class_for(arguments).new(arguments)

    def normalize(arguments) = class_for(arguments).normalize(arguments)

    def openable?(path) = File.file?(path) && FORMATS.values.any? { it.claims?(path) }

    def format(name)
      FORMATS.fetch(name) { raise Error, "unknown format #{name.inspect}, expected #{FORMATS.keys.join(" or ")}" }
    end

    def piped(text, format_name = nil)
      raise Error, "the input is empty" if text.strip.empty?

      chosen = format_name ? format(format_name) : FORMATS.fetch(DiffSource.recognises?(text) ? "diff" : "markdown")
      chosen.new(STDIN, text: text)
    end
  end
end
