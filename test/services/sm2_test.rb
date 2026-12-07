require "test_helper"

class Sm2Test < ActiveSupport::TestCase
  NOW = Time.utc(2026, 11, 21, 12, 0, 0)

  def review(grade, **state)
    start = { ease: 2.5, interval: 0, reps: 0, lapses: 0 }.merge(state)
    Sm2.review(**start, grade: grade, now: NOW)
  end

  test "the first good review comes back in 1 day, the second in 3" do
    first = review("good")
    assert_equal [ 1, 1 ], [ first[:reps], first[:interval] ]
    assert_equal NOW + 1.day, first[:due_at]

    second = review("good", reps: 1, interval: 1)
    assert_equal 3, second[:interval]
  end

  test "later reviews multiply the interval by the ease" do
    third = review("good", reps: 2, interval: 3)
    assert_equal 8, third[:interval]
  end

  test "easy waits longer than good" do
    good = review("good", reps: 2, interval: 3)
    easy = review("easy", reps: 2, interval: 3)
    assert_operator easy[:interval], :>, good[:interval]
  end

  test "again resets progress, counts a lapse and returns in 10 minutes" do
    result = review("again", reps: 4, interval: 20)
    assert_equal [ 0, 0, 1 ], [ result[:reps], result[:interval], result[:lapses] ]
    assert_equal NOW + 10.minutes, result[:due_at]
    assert_in_delta 2.3, result[:ease], 0.001
  end

  test "ease never drops below 1.3" do
    assert_in_delta 1.3, review("hard", ease: 1.35, reps: 2, interval: 3)[:ease], 0.001
    assert_in_delta 1.3, review("again", ease: 1.3)[:ease], 0.001
  end

  test "accepts symbols and rejects unknown grades" do
    assert_equal 1, review(:good)[:interval]
    assert_raises(KeyError) { review("perfect") }
  end
end
