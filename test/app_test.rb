require_relative "test_helper"

class AppTest < Minitest::Test
  PAGES = {
    "first" => <<~PAGE,
      FIRST(1)            Manual            FIRST(1)

      NAME
           first - the first page

      DETAILS
      #{"     filler\n" * 30}
      SEE ALSO
           second(1), missing(1)

      X                                     FIRST(1)
    PAGE
    "second" => <<~PAGE
      SECOND(1)           Manual           SECOND(1)

      NAME
           second - the other page

      X                                    SECOND(1)
    PAGE
  }.freeze

  class Source
    def self.for(arguments) = new(arguments)

    def initialize(arguments)
      @name = arguments.last
    end

    def load(_width)
      page = PAGES.fetch(@name) { raise BMan::Error, "No manual entry for #{@name}" }
      BMan::ManSource.parse(page, fallback_title: @name)
    end
  end

  class Terminal
    attr_reader :frame

    def initialize(events)
      @events = events
    end

    def size = [12, 100]

    def draw(screen)
      @frame = screen.to_s
    end

    def session
      yield @events
    end
  end

  def run_app(*events, **options)
    terminal = Terminal.new(events)
    BMan::App.new(BMan::Library.new(source: Source), ["first"], terminal: terminal, **options).run
    terminal.frame.gsub(/\e\[\d+;\d+H/, "\n").gsub(/\e\[[\d;?]*[a-zA-Z]/, "")
  end

  def type(text) = text.chars

  def test_follows_a_reference_from_a_search_and_comes_back
    followed = [*type("/second"), :enter, :enter]

    assert_includes run_app(*followed), "second - the other page"
    assert_includes run_app(*followed, :backspace), "[1/1]"
    assert_includes run_app(*followed, :backspace, :ctrl_right), "second - the other page"
  end

  def test_opens_a_reference_with_hint_letters
    assert_includes run_app("G", "r", "s"), "second - the other page"
  end

  def test_q_hides_the_hints_without_quitting
    frame = run_app("G", "r", "q", "g")

    assert_includes frame, "first - the first page"
    refute_includes frame, "q or esc hide"
  end

  def test_returns_to_the_scroll_position_after_following
    frame = run_app("G", "r", "s", :ctrl_o)

    assert_includes frame, "second(1), missing(1)"
    assert_includes frame, "100%"
  end

  def test_stays_put_when_the_referenced_page_is_missing
    frame = run_app("G", "r", "m")

    assert_includes frame, "No manual entry for missing"
    assert_includes frame, "second(1), missing(1)"
  end

  def test_shows_destinations_only_when_there_is_somewhere_to_go
    followed = ["G", "r", "s"]

    refute_match(/back:|forward:/, run_app("G"))
    assert_includes run_app(*followed), "^← back: FIRST(1)  100%"
    assert_includes run_app(*followed, :ctrl_o), "^→ forward: SECOND(1)"
  end

  def test_help_opens_and_q_closes_it_without_quitting
    assert_includes run_app("?"), "What this is"

    frame = run_app("?", "q", "G")

    refute_includes frame, "What this is"
    assert_includes frame, "second(1), missing(1)"
  end

  def test_a_question_mark_can_still_be_searched_for
    assert_includes run_app("/", "?"), "/?█"
  end

  def test_moving_inside_a_page_adds_no_history
    moves = ["G", "g", *type("/second"), :enter, :tab, :down, :enter, :tab, "m", :enter]

    frame = run_app(*moves, :backspace)

    assert_includes frame, "nothing to go back to"
    refute_includes frame, "back: FIRST"
  end

  def test_each_page_comes_back_as_it_was_left
    followed = ["G", "r", "s"]

    assert_includes run_app(*followed, :backspace), "second(1), missing(1)"
    assert_includes run_app(*followed, :backspace, "g", :ctrl_right, :backspace), "first - the first page"
    refute_includes run_app(*followed, :backspace, :backspace), "second - the other page"
  end

  def test_shows_each_entry_while_moving_through_the_outline
    assert_includes run_app(:tab, :down), "FIRST(1) › DETAILS"
    assert_includes run_app(:tab, :down, :down, :up), "FIRST(1) › DETAILS"
  end

  def test_home_and_end_move_to_the_ends_of_the_outline
    assert_includes run_app(:tab, :end), "FIRST(1) › SEE ALSO"
    assert_includes run_app(:tab, :end, :home), "FIRST(1) › NAME"
    assert_includes run_app(:tab, :end, :home), "tab page"
  end

  def test_can_start_with_the_outline_focused
    assert_includes run_app(focus_outline: true), "tab page"
    assert_includes run_app(:down, :enter, focus_outline: true), "FIRST(1) › DETAILS"
    refute_includes run_app(:tab, focus_outline: true), "tab page"
  end

  def test_reports_an_empty_history
    assert_includes run_app(:backspace), "nothing to go back to"
  end
end
