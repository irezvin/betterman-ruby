module BMan
  module UI
    module Input
      Mouse = Data.define(:action, :row, :col)

      TOKEN = /\e\[<\d+;\d+;\d+[Mm]|\e\[[\d;]*[~A-Za-z]|\eO[A-Za-z]|./m
      MOUSE = /\A\e\[<(\d+);(\d+);(\d+)([Mm])\z/
      MOUSE_ACTIONS = { 0 => :click, 64 => :wheel_up, 65 => :wheel_down, 128 => :back, 129 => :forward }.freeze

      KEYS = {
        "\e" => :escape,
        "\r" => :enter,
        "\n" => :enter,
        "\t" => :tab,
        "\e[Z" => :tab,
        "\u007F" => :backspace,
        "\b" => :backspace,
        "\u0003" => :interrupt,
        "\u0004" => :half_page_down,
        "\u000E" => :ctrl_n,
        "\u000F" => :ctrl_o,
        "\u0010" => :ctrl_p,
        "\u0015" => :half_page_up,
        "\u001C" => :ctrl_backslash,
        "\u001D" => :ctrl_bracket,
        "\e[1;5C" => :ctrl_right,
        "\e[1;5D" => :ctrl_left,
        "\e[A" => :up,
        "\e[B" => :down,
        "\e[C" => :right,
        "\e[D" => :left,
        "\eOA" => :up,
        "\eOB" => :down,
        "\eOC" => :right,
        "\eOD" => :left,
        "\e[H" => :home,
        "\e[F" => :end,
        "\e[1~" => :home,
        "\e[4~" => :end,
        "\e[5~" => :page_up,
        "\e[6~" => :page_down
      }.freeze

      module_function

      def parse(chunk)
        chunk.scan(TOKEN).filter_map { |token| event_for(token) }
      end

      def event_for(token)
        if (match = MOUSE.match(token))
          mouse_event(*match.captures)
        elsif KEYS.key?(token)
          KEYS[token]
        elsif token.match?(/\A[[:print:]]\z/)
          token
        end
      end

      def mouse_event(button, col, row, state)
        action = MOUSE_ACTIONS[button.to_i]
        return unless action && state == "M"

        Mouse.new(action: action, row: row.to_i - 1, col: col.to_i - 1)
      end
    end
  end
end
