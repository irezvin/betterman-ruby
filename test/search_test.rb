require_relative "test_helper"

class SearchTest < Minitest::Test
  include ManFixtures

  def test_prefers_a_matching_header_over_an_earlier_mention
    page = document
    search = BMan::Search.new(page, "-depth")

    assert_equal "-depth", page.node_at(search.current.line).title
    assert_equal page.node_at(search.current.line).start_line, search.current.line
  end

  def test_follows_document_order_for_queries_that_are_not_options
    page = document
    search = BMan::Search.new(page, "warn")

    assert_equal line_number(page, "-warn, -nowarn"), search.current.line
  end

  def test_keeps_ancestors_of_matching_leaves_visible
    search = BMan::Search.new(document, "POSIXLY_CORRECT")

    assert_equal ["EXPRESSION", "FIND(1)", "GLOBAL OPTIONS", "-warn, -nowarn"].sort,
                 search.visible_nodes.map(&:title).sort
  end

  def test_cycles_through_matches_in_both_directions
    search = BMan::Search.new(document, "-depth")
    start = search.index

    search.advance(1)
    search.advance(-1)

    assert_equal start, search.index
  end

  def test_is_case_sensitive_only_when_the_query_has_capitals
    assert BMan::Search.new(document, "posixly").found?
    refute BMan::Search.new(document, "Posixly").found?
  end
end
