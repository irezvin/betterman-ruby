module BMan
  module UI
    module Ansi
      CODES = {
        bold: "1",
        dim: "2",
        italic: "3;32",
        italic_fallback: "4;32",
        code: "38;5;180",
        keyword: "38;5;175",
        string: "38;5;150",
        comment: "38;5;245",
        number: "38;5;215",
        constant: "38;5;80",
        definition: "38;5;117",
        added: "32",
        removed: "31",
        added_change: "97;42;1",
        removed_change: "97;41;1",
        reference: "4;36",
        selected_reference: "97;45;1",
        hint: "97;41;1",
        reverse: "7",
        match: "30;43",
        current_match: "30;46",
        bar: "37;44",
        bar_active: "30;47",
        menu: "30;47",
        menu_selected: "37;44;1",
        heading: "1;33"
      }.freeze

      module_function

      def paint(text, *styles)
        codes = styles.compact.map { |style| code(style) }
        return text if codes.empty?

        "\e[#{codes.join(";")}m#{text}\e[0m"
      end

      def code(style)
        style = :italic_fallback if style == :italic && !italics?
        CODES.fetch(style)
      end

      def italics?
        return @italics if defined?(@italics)

        @italics = system("tput", "sitm", out: File::NULL, err: File::NULL) == true
      end

      def fit(text, width)
        return "" if width <= 0
        return text.ljust(width) if text.length <= width

        "#{text[0, width - 1]}…"
      end
    end
  end
end
