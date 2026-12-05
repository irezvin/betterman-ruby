require_relative "test_helper"

class ReferenceScannerTest < Minitest::Test
  def scan(*texts)
    BMan::ReferenceScanner.new(texts.map { |text| BMan::StyledLine.new(text) }).scan
  end

  def test_finds_names_with_their_sections
    references = scan("     chmod(1), perf_event(2) and openssl(1ssl). Not f(x) or call().")

    assert_equal ["chmod(1)", "perf_event(2)", "openssl(1ssl)"], references.map(&:label)
    assert_equal ["1", "chmod"], references.first.arguments
  end

  def test_joins_a_name_split_after_a_hyphen
    reference, = scan("     see the help message shown by git-", "     switch(1) or later")

    assert_equal "git-switch(1)", reference.label
    assert_equal [0, 1], reference.spans.map(&:line)
    assert reference.overlaps?(1, 5..5)
  end
end
