require "test_helper"

class DeckTest < ActiveSupport::TestCase
  def scan_data
    {
      "title" => "Guitar gear",
      "cards" => [ { "front" => "Q1", "back" => "A1" }, { "front" => "Q2", "back" => "A2" } ],
      "quiz" => [ { "question" => "Which?", "options" => %w[a b c d], "answer_index" => 1, "explanation" => "b" } ]
    }
  end

  test "create_from_scan! saves the deck, cards and quiz questions" do
    deck = Deck.create_from_scan!(owner_token: "owner-1", data: scan_data)

    assert_equal "Guitar gear", deck.title
    assert_equal %w[Q1 Q2], deck.cards.map(&:front)
    assert_equal [ %w[a b c d] ], deck.quiz_questions.map(&:options)
  end

  test "create_from_scan! is all or nothing" do
    data = scan_data.merge("quiz" => [ { "question" => "Bad", "options" => %w[a b], "answer_index" => 9, "explanation" => "" } ])

    assert_raises(ActiveRecord::RecordInvalid) { Deck.create_from_scan!(owner_token: "owner-1", data: data) }
    assert_equal 0, Deck.count
    assert_equal 0, Card.count
  end

  test "owned_by only returns the decks of that owner" do
    mine = Deck.create!(owner_token: "me", title: "Mine")
    Deck.create!(owner_token: "someone-else", title: "Theirs")
    assert_equal [ mine ], Deck.owned_by("me").to_a
  end

  test "stats count fresh, learning, known, due and weak cards" do
    deck = Deck.create!(owner_token: "o", title: "Stats")
    deck.cards.create!(front: "new", back: "a")
    deck.cards.create!(front: "learning", back: "a", reps: 1, interval: 1, due_at: 1.day.from_now)
    deck.cards.create!(front: "known", back: "a", reps: 4, interval: 10, due_at: 10.days.from_now)
    deck.cards.create!(front: "weak", back: "a", lapses: 2, due_at: 5.minutes.from_now)

    assert_equal({ fresh: 1, learning: 2, known: 1, due: 1, weak: 1, total: 4 }, deck.stats)
    assert_equal [ "weak" ], deck.weak_cards.map(&:front)
  end

  test "deleting a deck deletes everything inside it" do
    deck = Deck.create_from_scan!(owner_token: "o", data: scan_data)
    deck.destroy
    assert_equal [ 0, 0 ], [ Card.count, QuizQuestion.count ]
  end

  test "the title is required" do
    assert_not Deck.new(owner_token: "o", title: " ").valid?
  end
end
