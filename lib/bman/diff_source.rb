module BMan
  class DiffSource < FileSource
    EXTENSIONS = [".diff", ".patch"].freeze
    COLOR = /\e\[[\d;]*m/
    GIT_OUTPUT = /\A(?:diff --git |commit \h{7,40}\b|From \h{40} )/
    CODE_FENCE = /^(?:```|~~~)/
    PATCH_LINE = /^(?:diff --git |@@ -\d)/

    def self.recognises?(text)
      plain = text.gsub(COLOR, "")
      return true if plain.match?(GIT_OUTPUT)

      !plain.match?(CODE_FENCE) && plain.match?(PATCH_LINE)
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
