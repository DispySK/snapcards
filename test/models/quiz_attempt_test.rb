require "test_helper"

class QuizAttemptTest < ActiveSupport::TestCase
  setup do
    @deck = Deck.create!(owner_token: "owner-1", title: "Quiz deck")
    6.times { |i| @deck.cards.create!(front: "Question #{i}", back: "Answer #{i}") }
    @deck.quiz_questions.create!(question: "Pick B", options: %w[A B C D], answer_index: 1, explanation: "B")
  end

  def answer_right(attempt)
    item = attempt.current
    if item["kind"] == "write"
      attempt.answer!(typed: item["answer_text"])
    else
      attempt.answer!(choice: item["answer_index"])
    end
  end

  def answer_wrong(attempt)
    item = attempt.current
    if item["kind"] == "write"
      attempt.answer!(typed: "zzzzzz")
    else
      attempt.answer!(choice: (item["answer_index"] + 1) % item["options"].size)
    end
  end

  test "start_for builds a quiz, or nil when there is nothing to ask" do
    attempt = QuizAttempt.start_for(@deck)
    assert_equal attempt.items.size, attempt.total
    assert_operator attempt.total, :>, 0
    assert_nil QuizAttempt.start_for(Deck.create!(owner_token: "o", title: "Empty"))
  end

  test "a right answer raises the score and the streak" do
    attempt = QuizAttempt.start_for(@deck)
    answer_right(attempt)
    assert_equal [ 1, 1 ], [ attempt.score, attempt.streak ]
    assert_equal "right", attempt.current["result"]
  end

  test "a wrong answer resets the streak and brings the question back once" do
    attempt = QuizAttempt.start_for(@deck)
    total = attempt.items.size
    answer_wrong(attempt)

    assert_equal [ 0, 0 ], [ attempt.score, attempt.streak ]
    assert_equal total + 1, attempt.items.size
    retry_item = attempt.items.last
    assert retry_item["retry"]
    assert_nil retry_item["result"]
  end

  test "a missed card question counts as a lapse (weak spot)" do
    attempt = QuizAttempt.start_for(@deck)
    attempt.items.size.times do
      break if attempt.finished?
      answer_wrong(attempt)
      attempt.advance!
    end
    assert_operator @deck.cards.sum(:lapses) + @deck.quiz_questions.sum(:misses), :>, 0
  end

  test "you cannot answer the same question twice" do
    attempt = QuizAttempt.start_for(@deck)
    answer_right(attempt)
    assert_equal false, attempt.answer!(choice: 0, typed: "x")
    assert_equal 1, attempt.score
  end

  test "advance only works after answering" do
    attempt = QuizAttempt.start_for(@deck)
    attempt.advance!
    assert_equal 0, attempt.position
    answer_right(attempt)
    attempt.advance!
    assert_equal 1, attempt.position
  end

  test "an answer without a choice or text is ignored" do
    attempt = QuizAttempt.start_for(@deck)
    assert_equal false, attempt.answer!
    assert_not attempt.answered?
  end

  test "answering everything right finishes with a perfect score" do
    attempt = QuizAttempt.start_for(@deck)
    until attempt.finished?
      answer_right(attempt)
      attempt.advance!
    end
    assert_equal attempt.total, attempt.score
    assert_in_delta 100, attempt.percent, 0.01
  end

  test "retried questions do not count for the score" do
    attempt = QuizAttempt.start_for(@deck)
    answer_wrong(attempt)
    attempt.advance!
    until attempt.finished?
      answer_right(attempt)
      attempt.advance!
    end
    assert_equal attempt.total - 1, attempt.score
  end
end
