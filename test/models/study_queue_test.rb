require "test_helper"

class StudyQueueTest < ActiveSupport::TestCase
  setup do
    @deck = Deck.create!(owner_token: "owner-1", title: "Study deck")
    @cards = Array.new(3) { |i| @deck.cards.create!(front: "Q#{i}", back: "A#{i}") }
    @session = {}
    @queue = StudyQueue.new(@session, @deck)
  end

  test "is inactive until started" do
    assert_not @queue.active?
    assert_nil @queue.current_card
  end

  test "start! queues the due cards in order" do
    @queue.start!
    assert @queue.active?
    assert_equal 3, @queue.total
    assert_equal @cards.first, @queue.current_card
  end

  test "only due cards are queued, unless you ask for all" do
    @cards.last.update!(due_at: 3.days.from_now)
    @queue.start!
    assert_equal 2, @queue.total
    @queue.start!(all: true)
    assert_equal 3, @queue.total
  end

  test "answering moves on to the next card" do
    @queue.start!
    @queue.answered!(@queue.current_card, "good")
    assert_equal @cards[1], @queue.current_card
    assert_equal 1, @queue.reviewed
    assert_in_delta 33.3, @queue.percent, 0.1
  end

  test "again sends the card to the back of the queue" do
    @queue.start!
    first = @queue.current_card
    @queue.answered!(first, "again")
    assert_equal @cards[1], @queue.current_card
    assert_equal 0, @queue.reviewed

    2.times { @queue.answered!(@queue.current_card, "good") }
    assert_equal first, @queue.current_card
    @queue.answered!(first, "good")
    assert_nil @queue.current_card
    assert_equal 3, @queue.reviewed
  end

  test "cards deleted during the session are skipped" do
    @queue.start!
    @cards.first.destroy
    assert_equal @cards[1], @queue.current_card
  end

  test "a session started for another deck does not count" do
    @queue.start!
    other = Deck.create!(owner_token: "owner-1", title: "Other")
    assert_not StudyQueue.new(@session, other).active?
  end

  test "survives a round trip through JSON, like the session cookie does" do
    @queue.start!
    restored = JSON.parse(@session.to_json)
    assert StudyQueue.new(restored, @deck).active?
    assert_equal @cards.first, StudyQueue.new(restored, @deck).current_card
  end
end
