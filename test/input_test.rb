require_relative "test_helper"

class InputTest < Minitest::Test
  def test_parses_keys_and_mouse_clicks
    events = BMan::UI::Input.parse("n\e[A\e[<0;10;3M\e[<0;10;3m\e")

    assert_equal ["n", :up, BMan::UI::Input::Mouse.new(action: :click, row: 2, col: 9), :escape], events
  end

  def test_treats_shift_tab_like_tab
    assert_equal [:tab, :tab], BMan::UI::Input.parse("\t\e[Z")
  end

  def test_parses_the_match_navigation_chords
    assert_equal [:ctrl_n, :ctrl_p], BMan::UI::Input.parse("\u000E\u0010")
  end
end
