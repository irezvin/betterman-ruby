require_relative "test_helper"

class HistoryTest < Minitest::Test
  def test_walks_back_and_forward
    history = BMan::History.new
    history.push(:first)

    assert_equal :first, history.back(:second)
    assert_equal :second, history.forward(:first)
    assert_equal :first, history.previous
  end

  def test_names_the_neighbouring_positions
    history = BMan::History.new
    history.push(:first)

    assert_equal [:first, nil], [history.previous, history.upcoming]
    history.back(:second)
    assert_equal [nil, :second], [history.previous, history.upcoming]
  end

  def test_a_new_step_discards_the_forward_stack
    history = BMan::History.new
    history.push(:first)
    history.back(:second)

    history.push(:third)

    assert_nil history.forward(:fourth)
  end

  def test_has_nowhere_to_go_when_empty
    assert_nil BMan::History.new.back(:here)
  end
end
