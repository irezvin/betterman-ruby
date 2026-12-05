require_relative "test_helper"
require_relative "app_test"
require "tmpdir"
require "stringio"

class DiffTest < Minitest::Test
  LOG = <<~LOG
    commit 1111111aaaaaaa (HEAD -> main)
    Author: Someone <someone@example.com>

        Add greeting

    diff --git a/notes.md b/notes.md
    index 000..111 100644
    --- a/notes.md
    +++ b/notes.md
    @@ -1,3 +1,3 @@ def greet
     keep
    --- not a header
    +++ not a header either
     keep
    @@ -10 +10 @@
    -old
    +new
    \\ No newline at end of file

    commit 2222222bbbbbbb
    Author: Someone <someone@example.com>

        Remove it

    diff --git a/gone.txt b/gone.txt
    deleted file mode 100644
    --- a/gone.txt
    +++ /dev/null
    @@ -1 +0,0 @@
    -bye
  LOG

  PLAIN = <<~PATCH
    --- old/one.rb\t2026-01-01
    +++ new/one.rb\t2026-01-02
    @@ -1 +1 @@
    -a
    +b
    --- old/two.rb
    +++ new/two.rb
    @@ -1 +1 @@
    -c
    +d
  PATCH

  def load(text, width: 80) = BMan::Source.piped(text).load(width)

  def outline(document) = document.nodes.map { |node| [node.depth, node.title] }

  def styles_of(document, text)
    line = document.lines.find { |candidate| candidate.text == text }
    line.styles.uniq
  end

  def test_outlines_a_single_commit_as_files_and_changes
    single = LOG.split(/^(?=commit 2)/).first

    assert_equal [[1, "notes.md"], [2, "2: +1 -1"], [2, "10: +1 -1"]], outline(load(single))
  end

  def test_groups_files_by_commit_when_there_are_several
    assert_equal [
      [1, "1111111a Add greeting"],
      [2, "notes.md"],
      [3, "2: +1 -1"],
      [3, "10: +1 -1"],
      [1, "2222222b Remove it"],
      [2, "- gone.txt"],
      [3, "1: -1"]
    ], outline(load(LOG))
  end

  def test_counts_hunk_lines_so_content_is_not_mistaken_for_a_header
    page = load(LOG)

    assert_equal :removed, styles_of(page, "--- not a header").first
    assert_equal :added, styles_of(page, "+++ not a header either").first
  end

  def test_outlines_a_patch_without_git_headers
    assert_equal ["new/one.rb", "1: +1 -1", "new/two.rb", "1: +1 -1"], outline(load(PLAIN)).map(&:last)
  end

  def test_marks_new_files_and_leaves_out_empty_counts
    git = "diff --git a/a.rb b/a.rb\nnew file mode 100644\n--- /dev/null\n+++ b/a.rb\n@@ -0,0 +1,2 @@\n+x\n+y\n" \
          "diff --git a/empty b/empty\nnew file mode 100644\n"
    plain = "--- /dev/null\n+++ b/new.rb\n@@ -0,0 +1 @@\n+x\n--- a/old.rb\n+++ /dev/null\n@@ -1 +0,0 @@\n-x\n"

    assert_equal ["+ a.rb", "1: +2", "+ empty"], outline(load(git)).map(&:last)
    assert_equal ["+ new.rb", "1: +1", "- old.rb", "1: -1"], outline(load(plain)).map(&:last)
  end

  def test_does_not_guess_that_an_empty_side_means_a_new_file
    page = load("--- a/was_empty\n+++ b/was_empty\n@@ -0,0 +1 @@\n+x\n")

    assert_equal ["was_empty", "1: +1"], outline(page).map(&:last)
  end

  def test_wraps_long_lines_and_expands_tabs
    page = load("@@ -0,0 +1 @@\n+\tindented #{"x" * 50}\n", width: 20)

    assert page.lines.all? { |line| line.text.length <= 20 }
    assert page.lines[1].text.start_with?("+    indented")
  end

  def test_never_passes_control_characters_to_the_terminal
    page = load("@@ -0,0 +1 @@\n+evil \e]0;title\a\n")

    refute page.lines.any? { |line| line.text.match?(/[[:cntrl:]]/) }
  end

  def test_links_files_that_exist_and_can_be_opened
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, "notes.md"), "# Notes\n")

      page = Dir.chdir(directory) { load(LOG) }

      assert_equal ["notes.md"], page.references.map(&:label)
    end
  end

  def changed_parts(old, new)
    comparison = BMan::Diff::LineComparison.new(old, new)
    [[old, comparison.old_changes], [new, comparison.new_changes]].map do |text, columns|
      columns.sort.slice_when { |a, b| b != a + 1 }.map { |run| text[run.first..run.last] }
    end
  end

  def test_narrows_a_change_to_the_characters_that_differ
    assert_equal [[], ["u"]], changed_parts("set color = 1", "set colour = 1")
    assert_equal [["6"], ["7"]], changed_parts("year 2026", "year 2027")
  end

  def test_marks_whole_words_when_they_have_little_in_common
    assert_equal [["apple"], ["zebra"]], changed_parts("eat the apple now", "eat the zebra now")
  end

  def highlighted(document, style)
    document.lines.filter_map do |line|
      marked = line.text.chars.select.with_index { |_, column| line.styles[column] == style }
      marked.join unless marked.empty?
    end
  end

  def test_pairs_each_removed_line_with_its_replacement
    page = load("@@ -1,3 +1,4 @@\n-totally unrelated\n-width = 80\n-\treturn width\n+width = 100\n+brand new\n+\treturn widths\n x\n")

    assert_equal ["80"], highlighted(page, :removed_change)
    assert_equal ["100", "s"], highlighted(page, :added_change)
  end

  def test_shows_a_change_in_trailing_spaces
    page = load("@@ -1 +1 @@\n-end\n+end  \n")

    assert_equal ["  "], highlighted(page, :added_change)
  end

  def test_guesses_the_format_of_piped_input
    assert_instance_of BMan::DiffSource, BMan::Source.piped(LOG)
    assert_instance_of BMan::MarkdownSource, BMan::Source.piped("# Title\n")
    assert_instance_of BMan::MarkdownSource, BMan::Source.piped(LOG, "markdown")
  end

  def test_chooses_a_source_by_file_name
    assert_equal BMan::DiffSource, BMan::Source.class_for(["x.patch"])
    assert_equal BMan::MarkdownSource, BMan::Source.class_for(["x.MD"])
    assert_equal BMan::ManSource, BMan::Source.class_for(["3", "printf"])
  end

  def run_cli(*arguments, input: "")
    output = StringIO.new
    errors = StringIO.new
    status = BMan::CLI.new(arguments, input: StringIO.new(input), output: output, errors: errors).run
    [status, output.string, errors.string]
  end

  def test_prints_the_outline_of_piped_input
    status, output, = run_cli("-", input: PLAIN)

    assert_equal 0, status
    assert_equal "stdin\n  new/one.rb\n    1: +1 -1\n  new/two.rb\n    1: +1 -1\n", output
  end

  def test_applies_a_named_format_to_a_file
    Dir.mktmpdir do |directory|
      path = File.join(directory, "changes.txt")
      File.write(path, PLAIN)

      _, output, = run_cli("--format", "diff", path)

      assert_includes output, "new/two.rb"
    end
  end

  def test_does_not_mistake_the_outline_flag_for_a_page
    status, output, = run_cli("-o", "-", input: PLAIN)

    assert_equal 0, status
    assert_includes output, "new/one.rb"
  end

  def test_explains_bad_input
    assert_includes run_cli("-", input: " \n").last, "the input is empty"
    assert_includes run_cli("--format", "pdf", "x").last, "unknown format"
    assert_includes run_cli("--format").last, "--format needs a name"
  end
end
