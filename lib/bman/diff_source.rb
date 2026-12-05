module BMan
  class DiffSource < FileSource
    EXTENSIONS = [".diff", ".patch"].freeze
    COLOR = /\e\[[\d;]*m/

    def self.recognises?(text)
      plain = text.gsub(COLOR, "")
      plain.match?(/^(?:diff --git |@@ -\d)/) || plain.match?(/\A(?:commit \h{7,40}\b|From \h{40} )/)
    end

    private

    def render(source, width)
      lines = source.gsub(COLOR, "").lines.map { it.chomp.delete_suffix("\r") }
      files = Diff::FileFinder.new([directory, Dir.pwd])

      parsed = Diff::Highlighter.new.highlight(Diff::Parser.new(lines).parse)

      Diff::Renderer.new(width: width, files: files).render(parsed)
    end
  end
end
