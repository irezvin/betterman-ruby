require_relative "test_helper"

class StyledLineTest < Minitest::Test
  def test_decodes_bold_and_underline_overstrikes
    line = BMan::StyledLine.parse("a b\bb _\bc")

    assert_equal "a b c", line.text
    assert_equal [nil, nil, :bold, nil, :underline], line.styles
  end

  def test_treats_a_bold_underscore_as_bold
    assert_equal [:bold], BMan::StyledLine.parse("_\b_").styles
  end
end
