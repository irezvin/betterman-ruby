require_relative "test_helper"

class ViewportTest < Minitest::Test
  def test_shows_the_header_when_it_fits_on_screen_with_the_match
    viewport = BMan::Viewport.new(total: 200, height: 20)

    viewport.reveal(65, heading: 50)

    assert_equal 50, viewport.top
  end

  def test_centres_the_match_when_the_header_is_too_far_away
    viewport = BMan::Viewport.new(total: 200, height: 20)

    viewport.reveal(90, heading: 50)

    assert_equal 80, viewport.top
    assert viewport.visible?(90)
  end
end
