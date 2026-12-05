require_relative "test_helper"
require_relative "app_test"
require "tmpdir"

class MarkdownTest < Minitest::Test
  def setup
    @directory = Dir.mktmpdir
  end

  def teardown
    FileUtils.remove_entry(@directory)
  end

  def write(name, text)
    path = File.join(@directory, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
    path
  end

  def load(text, width: 60)
    BMan::Source.for([write("page.md", text)]).load(width)
  end

  def rendered(text, **options) = load(text, **options).lines.map(&:text)

  def test_builds_the_outline_from_headings
    page = load(<<~MARKDOWN)
      # Title
      ## First
      ### Deeper
      Second
      ------
      ```
      # not a heading
      ```
    MARKDOWN

    assert_equal [[1, "Title"], [2, "First"], [3, "Deeper"], [2, "Second"]],
                 page.nodes.map { |node| [node.depth, node.title] }
  end

  def test_draws_tables_with_box_characters
    lines = rendered(<<~MARKDOWN)
      | Key | Action |
      |:----|-------:|
      | `j` | down   |
      | a\\|b | up   |
    MARKDOWN

    assert_equal [
      "┌─────┬────────┐",
      "│ Key │ Action │",
      "├─────┼────────┤",
      "│ j   │   down │",
      "│ a|b │     up │",
      "└─────┴────────┘"
    ], lines
  end

  def test_wraps_wide_tables_to_the_page
    lines = rendered("| a | b |\n|---|---|\n| #{"word " * 30}| x |\n", width: 40)

    assert lines.size > 6
    assert lines.all? { |line| line.length <= 40 }
  end

  def test_stacks_a_table_with_too_many_columns_for_the_page
    header = (1..12).map { |n| "h#{n}" }.join("|")
    lines = rendered("|#{header}|\n|#{"-|" * 12}\n|#{header.tr("h", "v")}|\n", width: 40)

    assert_includes lines, "h12: v12"
    assert lines.all? { |line| line.length <= 40 }
  end

  def test_shows_the_source_as_written
    source = <<~'MARKDOWN'
      ---
      title: x
      ---
      # Title ##

      Some *text*, **more**, `a_b` and \* kept
      on two lines.
      - one
        - [x] two

          still the second item

      > quoted
      <!-- note -->
      ```ruby
      x = 1
      ```
      Other
      -----

          indented code
    MARKDOWN

    assert_equal source.lines(chomp: true), rendered(source)
    assert_equal ["Title", "Other"], load(source).nodes.map(&:title)
  end

  def test_styles_markup_without_removing_it
    line = load("*it* **bo** `c*d*` snake_case_name").lines.first
    styled = line.text.chars.zip(line.styles).chunk_while { |a, b| a.last == b.last }
                 .filter_map { |run| [run.map(&:first).join, run.first.last] if run.first.last }

    assert_equal [["*it*", :italic], ["**bo**", :bold], ["`c*d*`", :code]], styled
  end

  def test_wraps_long_lines_under_their_marker
    lines = rendered("- alpha beta gamma delta
> epsilon zeta eta theta
", width: 16)

    assert_equal ["- alpha beta", "  gamma delta", "> epsilon zeta", "  eta theta"], lines
  end

  def test_keeps_the_indent_of_tables_and_code_in_lists
    lines = rendered("- item

  | a |
  |---|
  | b |

  ```
  code
    more
  ```
")

    assert_equal ["- item", "", "  ┌───┐", "  │ a │", "  ├───┤", "  │ b │", "  └───┘", "",
                  "  ```", "  code", "    more", "  ```"], lines
  end

  def test_links_only_to_markdown_files_that_exist_and_to_headings
    write("docs/other.md", "# Other\n")

    page = load(<<~MARKDOWN)
      See [the other](docs/other.md#other), [missing](gone.md), [web](https://example.com),
      [here](#top) and [by name][ref].

      [ref]: docs/other.md
    MARKDOWN

    assert_equal ["the other", "here", "by name"], page.references.map(&:label)
    assert_equal [File.join(@directory, "docs/other.md")], page.references.first.arguments
    assert_equal "other", page.references.first.fragment
    assert_includes page.lines.map(&:text).join(" "), "[missing](gone.md)"
  end

  def test_keeps_a_wrapped_link_as_one_reference
    write("other.md", "x")

    page = load("some words before [a rather long link label](other.md)", width: 30)

    assert_equal 1, page.references.size
    assert_operator page.references.first.spans.size, :>, 1
  end

  def test_numbers_repeated_heading_anchors
    page = load("## Set Up!\n## Set up\n")

    assert_equal ["set-up", "set-up-1"], page.nodes.map(&:anchor)
  end

  def test_follows_a_link_to_a_heading_in_another_file_and_comes_back
    write("other.md", "# Other\n#{"text\n\n" * 20}## Target\n\narrived here\n#{"\ntail\n" * 20}")
    path = write("page.md", "# Start\n\n[go](other.md#target)\n")
    terminal = AppTest::Terminal.new(["}", :enter])

    BMan::App.new(BMan::Library.new, [path], terminal: terminal).run

    assert_includes terminal.frame, "arrived here"
    assert_includes terminal.frame, "back: page.md"
  end

  def test_reports_a_missing_file
    error = assert_raises(BMan::Error) { BMan::Source.for([File.join(@directory, "no.md")]).load(60) }

    assert_includes error.message, "no.md"
  end
end
