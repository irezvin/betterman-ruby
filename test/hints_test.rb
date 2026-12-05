require_relative "test_helper"

class HintsTest < Minitest::Test
  def hints_for(*texts, visible: 0...texts.size)
    lines = texts.map { |text| BMan::StyledLine.new(text) }
    references = BMan::ReferenceScanner.new(lines).scan
    BMan::UI::Hints.new(references, lines: lines, visible: visible)
  end

  def letters(hints, line = 0)
    hints.spots_on(line).sort_by(&:column).map { |spot| [spot.letter, spot.column] }
  end

  def test_uses_the_initial_of_each_name
    hints = hints_for("  chmod(1), locate(1)")

    assert_equal [["c", 2], ["l", 12]], letters(hints)
    assert_equal "locate(1)", hints.reference_for("l").label
  end

  def test_prefers_the_distinctive_part_of_a_compound_name
    assert_equal [["c", 6], ["s", 20]], letters(hints_for("  git-commit(1) git-switch(1)"))
  end

  def test_takes_another_letter_of_the_name_when_the_initial_is_used
    assert_equal [["c", 2], ["t", 10]], letters(hints_for("  cat(1) ct(1)"))
  end

  def test_uses_the_space_before_a_name_with_no_letter_left
    hints = hints_for("  l(1) l(1) l(1)")

    assert_equal [["l", 2], ["a", 6], ["b", 11]], letters(hints)
  end

  def test_moves_an_earlier_hint_to_keep_a_later_one_inside_its_name
    hints = hints_for("  st(1) s(1)")

    assert_equal [["t", 3], ["s", 8]], letters(hints)
  end

  def test_never_offers_q
    assert_equal [["u", 3], ["a", 11]], letters(hints_for("  qu(1) and q(1)"))
  end

  def test_leaves_a_reference_unlabelled_rather_than_cover_text
    assert_equal [["a", 2]], letters(hints_for("  a(1),(a(1))"))
  end

  def test_places_the_letter_of_a_split_name_on_a_visible_line
    texts = ["  see git-", "  switch(1)"]

    assert_equal [["s", 2]], letters(hints_for(*texts), 1)
    assert_equal [["g", 6]], letters(hints_for(*texts, visible: 0...1), 0)
  end
end
