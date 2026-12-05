module BMan
  module Syntax
    class Pygments
      COMMAND = ["python3", "-P", "-B", File.join(__dir__, "bman_pygments.py")].freeze

      def self.shared = @shared ||= new

      def initialize(command: COMMAND)
        @command = command
        @cache = {}
      end

      def prepare(requests)
        missing = requests.uniq.reject { @cache.key?(it) }
        return if missing.empty?

        missing.zip(tokenize(missing)) { |request, tokens| @cache[request] = lines(request.last, tokens) }
      end

      def highlight(language, source)
        prepare([[language, source]])
        @cache.fetch([language, source])
      end

      private

      def tokenize(requests)
        return [] if @unavailable

        output, _, status = Open3.capture3(*@command, stdin_data: JSON.generate(requests))
        return JSON.parse(output) if status.success?

        give_up
      rescue SystemCallError, JSON::ParserError
        give_up
      end

      def give_up
        @unavailable = true
        []
      end

      def lines(source, tokens)
        return unless tokens && tokens.map(&:last).join == source

        glyphs = tokens.flat_map { |type, text| Layout::Glyph.string(text, style: Theme.style(type)) }

        glyphs.each_with_object([[]]) do |glyph, lines|
          glyph.newline? ? lines << [] : lines.last << glyph
        end
      end
    end
  end
end
