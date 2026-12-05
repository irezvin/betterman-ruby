require_relative "test_helper"
require_relative "app_test"

class CodeBlockTest < Minitest::Test
  REVIEW = <<~MARKDOWN
    # lib/cart.rb

    ## Cart

    ### total

    ```diff
    @@ -29 +29 @@
    -    total = sum
    +    total = sum.round(2)
    @@ -40,0 +41 @@
    +    log
    ```

    ## `Item`

    ```patch
    -price = 1
    +price = 2
    ```
  MARKDOWN

  def load(markdown, width: 80) = BMan::Source.piped(markdown, "markdown").load(width)

  def outline(document) = document.nodes.map { |node| [node.depth, node.title] }

  def marked(document, style)
    document.lines.filter_map do |line|
      text = line.text.chars.select.with_index { |_, column| line.styles[column] == style }.join
      text unless text.empty?
    end
  end

  def test_puts_each_change_under_the_nearest_heading
    assert_equal [
      [1, "lib/cart.rb"],
      [2, "Cart"],
      [3, "total"],
      [4, "29: +1 -1"],
      [4, "41: +1"],
      [2, "Item"]
    ], outline(load(REVIEW))
  end

  def test_highlights_changes_inside_markdown
    page = load(REVIEW)

    assert_equal [".round(2)", "2"], marked(page, :added_change)
    assert_equal ["1"], marked(page, :removed_change)
  end

  def test_keeps_colouring_when_a_hunk_count_is_wrong
    page = load("```diff\n@@ -1 +1 @@\n-a\n+b\n+c\n@@ -9,9 +9,9 @@\n-d\n@@ -20 +20 @@\n+e\n```\n")

    assert_equal ["1: +1 -1", "9: -1", "20: +1"], outline(page).map(&:last)
    assert page.lines.any? { |line| line.text.include?("+c") && line.styles.include?(:added) }
  end

  def test_adds_no_entries_for_file_headers_inside_a_block
    page = load("# Review\n\n```diff\ndiff --git a/x b/x\n--- a/x\n+++ b/x\n@@ -1 +1 @@\n-a\n+b\n```\n")

    assert_equal ["Review", "1: +1 -1"], outline(page).map(&:last)
  end

  def test_tells_markdown_with_changes_apart_from_patches
    assert_instance_of BMan::MarkdownSource, BMan::Source.piped(REVIEW)
    assert_instance_of BMan::DiffSource, BMan::Source.piped("--- a\n+++ b\n@@ -1 +1 @@\n-a\n+b\n")
    assert_instance_of BMan::DiffSource, BMan::Source.piped("From #{"a" * 40} Mon\nSubject: x\n\n```\n@@ -1 +1 @@\n")
  end

  def pygments
    highlighter = BMan::Syntax::Pygments.new
    skip "Pygments is not installed" unless highlighter.highlight("ruby", "nil")
    highlighter
  end

  def styled_words(lines, style)
    lines.map { |glyphs| glyphs.select { |glyph| glyph.style == style }.map(&:char).join }
  end

  def test_highlights_code_while_keeping_the_text
    source = "\ndef total\n  \"żółć\\n\" # note\nend\n"

    lines = pygments.highlight("ruby", source)

    assert_equal source.split("\n", -1), lines.map { |glyphs| glyphs.map(&:char).join }
    assert_equal ["", "def", "", "end", ""], styled_words(lines, :keyword)
    assert_equal "# note", styled_words(lines, :comment)[2]
  end

  def test_leaves_unknown_languages_alone
    highlighter = pygments

    highlighter.prepare([["no-such-language", "x"], ["python", "if x: pass"]])

    assert_nil highlighter.highlight("no-such-language", "x")
    refute_nil highlighter.highlight("python", "if x: pass")
  end

  def test_works_without_pygments
    highlighter = BMan::Syntax::Pygments.new(command: ["/no/such/program"])

    assert_nil highlighter.highlight("ruby", "x = 1")
    assert_nil highlighter.highlight("ruby", "y = 2")
  end

  def test_reads_the_language_of_a_fence
    parsed = BMan::Markdown::BlockParser.new(["``` {.Python}", "x", "```", "~~~", "y", "~~~"]).parse

    assert_equal ["python", nil], parsed.map(&:language)
  end

  def test_gives_other_fences_no_entries
    page = load("# Title\n\n```ruby\n@@total = 1\n```\n\n    -plain\n")

    assert_equal ["Title"], outline(page).map(&:last)
    assert_empty marked(page, :removed)
  end
end
