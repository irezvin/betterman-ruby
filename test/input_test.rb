require_relative "test_helper"

class InputTest < Minitest::Test
  def test_parses_keys_and_mouse_clicks
    events = BMan::UI::Input.parse("n\e[A\e[<0;10;3M\e[<0;10;3m\e")

    assert_equal ["n", :up, BMan::UI::Input::Mouse.new(action: :click, row: 2, col: 9), :escape], events
  end
end
