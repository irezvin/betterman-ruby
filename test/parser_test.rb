require_relative "test_helper"

class ParserTest < Minitest::Test
  include ManFixtures

  def test_takes_the_title_from_the_page_header
    assert_equal "FIND(1)", document.title
  end

  def test_builds_the_taxonomy
    outline = document.nodes.map { |node| [node.depth, node.title] }

    assert_equal [
      [1, "NAME"],
      [1, "SYNOPSIS"],
      [1, "EXPRESSION"],
      [2, "GLOBAL OPTIONS"],
      [3, "-d"],
      [3, "-xdev"],
      [3, "-mount"],
      [3, "-depth"],
      [3, "-warn, -nowarn"],
      [4, "short"],
      [1, "VARIABLES"],
      [2, "user.name, user.email, author.name, author.email"],
      [2, "committer.name, committer.email, tagger.name, tagger.email"],
      [1, "BUGS"]
    ], outline
  end

  def test_returns_to_the_parent_item_after_a_nested_item
    page = document
    node = page.node_at(line_number(page, "Back in the warn item"))

    assert_equal "-warn, -nowarn", node.title
  end
end
