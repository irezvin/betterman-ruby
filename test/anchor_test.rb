require_relative "test_helper"

class AnchorTest < Minitest::Test
  include ManFixtures

  def test_finds_the_same_place_in_a_reparsed_document
    original = document
    line = line_number(original, "Turn warnings")
    reparsed = BMan::ManSource.parse(PAGE.sub("     An expression.", "     An\n     expression."), fallback_title: "find")

    anchor = BMan::Anchor.capture(original, line)

    assert_includes reparsed.lines[anchor.resolve(reparsed)].text, "Turn warnings"
  end

  def test_restores_folds_in_a_new_tree
    original = document
    tree = BMan::UI::TreePane.new(original)
    tree.focus
    tree.move(1)
    tree.move(1)
    tree.expand
    restored = BMan::UI::TreePane.new(document)

    restored.restore_folds(tree.folds)

    assert_equal tree.rows.map { |row| row.node.title }, restored.rows.map { |row| row.node.title }
  end
end
