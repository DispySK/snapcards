require "test_helper"

class AnswerMatcherTest < ActiveSupport::TestCase
  def assert_match_for(typed, answer)
    assert AnswerMatcher.match?(typed, answer), "expected #{typed.inspect} to be accepted for #{answer.inspect}"
  end

  def refute_match_for(typed, answer)
    assert_not AnswerMatcher.match?(typed, answer), "expected #{typed.inspect} to be rejected for #{answer.inspect}"
  end

  test "ignores case, punctuation and spaces" do
    assert_match_for "gitaartabs 90days", "gitaartabs 90 Days Access!"
    assert_match_for "Gitaartabs 90 days access", "gitaartabs 90 Days Access!"
    assert_match_for "mitochondria", "Mitochondria"
  end

  test "ignores accents" do
    assert_match_for "cafe", "Café"
  end

  test "accepts a shortened answer, even with a typo" do
    assert_match_for "gitaartab 90days", "gitaartabs 90 Days Access!"
    assert_match_for "407,80", "407,80 EUR."
    assert_match_for "407.80 eur", "407,80 EUR."
  end

  test "forgives a small typo" do
    assert_match_for "mitocondria", "Mitochondria"
  end

  test "rejects wrong answers" do
    refute_match_for "407,81", "407,80 EUR."
    refute_match_for "cat", "car"
    refute_match_for "nucleus", "Mitochondria"
    refute_match_for "", "anything"
  end

  test "rejects an answer that covers too little" do
    refute_match_for "gitaartabs", "gitaartabs 90 Days Access!"
  end
end
