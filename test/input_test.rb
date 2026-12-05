require_relative "test_helper"

class InputTest < Minitest::Test
  def test_parses_keys_and_mouse_clicks
    events = BMan::UI::Input.parse("n\e[A\e[<0;10;3M\e[<0;10;3m\e")

    assert_equal ["n", :up, BMan::UI::Input::Mouse.new(action: :click, row: 2, col: 9), :escape], events
  end

  def test_parses_history_keys_and_mouse_side_buttons
    events = BMan::UI::Input.parse("\u000F\u001C\u001D\e[1;5D\e[1;5C\e[<128;1;1M")

    assert_equal [:ctrl_o, :ctrl_backslash, :ctrl_bracket, :ctrl_left, :ctrl_right,
                  BMan::UI::Input::Mouse.new(action: :back, row: 0, col: 0)], events
  end

  def test_treats_shift_tab_like_tab
    assert_equal [:tab, :tab], BMan::UI::Input.parse("\t\e[Z")
  end

  def test_parses_the_match_navigation_chords
    assert_equal [:ctrl_n, :ctrl_p], BMan::UI::Input.parse("\u000E\u0010")
  end
end
