module BMan
  module UI
    module Ansi
      CODES = {
        bold: "1",
        dim: "2",
        underline: "4;32",
        reverse: "7",
        match: "30;43",
        current_match: "30;46;1",
        bar: "37;44",
        bar_active: "30;47;1",
        menu: "30;47",
        menu_selected: "37;44;1",
        heading: "1;33"
      }.freeze

      module_function

      def paint(text, *styles)
        codes = styles.compact.map { |style| CODES.fetch(style) }
        return text if codes.empty?

        "\e[#{codes.join(";")}m#{text}\e[0m"
      end

      def fit(text, width)
        return "" if width <= 0
        return text.ljust(width) if text.length <= width

        "#{text[0, width - 1]}…"
      end
    end
  end
end
