require_relative "test_helper"

class TreePaneTest < Minitest::Test
  def test_keeps_its_shape_while_focused
    document = BMan::ManSource.parse(ManFixtures::PAGE, fallback_title: "x")
    pane = BMan::UI::TreePane.new(document)
    parent = document.root.children.find { |node| !node.leaf? }
    pane.current = document.root.children.first
    pane.focus
    shown = pane.rows.map(&:node)

    pane.current = parent

    assert_equal shown, pane.rows.map(&:node)
  end

  include ManFixtures

  def test_collapses_a_heading_while_the_tree_is_filtered
    page = document
    tree = BMan::UI::TreePane.new(page)
    tree.filter = BMan::Search.new(page, "POSIXLY").visible_nodes
    tree.focus

    tree.collapse

    assert_equal ["EXPRESSION"], tree.rows.map { |row| row.node.title }
  end

  def test_pages_the_cursor_by_one_screen_of_the_tree
    tree = BMan::UI::TreePane.new(document)
    area = BMan::UI::Screen::Area.new(row: 0, col: 0, width: 30, height: 3)
    tree.draw(BMan::UI::Screen.new, area, focused: false)
    tree.focus

    tree.move_page(1)
    assert_equal tree.rows[2].node, tree.cursor

    tree.move_page(-1)
    assert_equal tree.rows[0].node, tree.cursor
  end
end
