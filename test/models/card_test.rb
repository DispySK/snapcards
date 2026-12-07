require "test_helper"

class CardTest < ActiveSupport::TestCase
  setup do
    @deck = Deck.create!(owner_token: "owner-1", title: "Test deck")
  end

  test "a new card is due right away and starts fresh" do
    card = @deck.cards.create!(front: "Q", back: "A")
    assert_in_delta Time.current, card.due_at, 5
    assert_equal 2.5, card.ease
    assert_equal :fresh, card.status
    assert_includes @deck.cards.due, card
  end

  test "front and back are required" do
    assert_not @deck.cards.new(front: "", back: "A").valid?
    assert_not @deck.cards.new(front: "Q", back: " ").valid?
  end

  test "review! saves the new schedule" do
    card = @deck.cards.create!(front: "Q", back: "A")
    card.review!("good")
    card.reload
    assert_equal [ 1, 1 ], [ card.reps, card.interval ]
    assert_operator card.due_at, :>, 23.hours.from_now
    assert_equal :learning, card.status
    assert_not_includes @deck.cards.due, card
  end

  test "forgetting a card counts a lapse" do
    card = @deck.cards.create!(front: "Q", back: "A")
    card.review!("again")
    assert_equal 1, card.reload.lapses
  end

  test "a card scheduled a week ahead counts as known" do
    card = @deck.cards.create!(front: "Q", back: "A", interval: 9, reps: 3)
    assert_equal :known, card.status
  end
end
