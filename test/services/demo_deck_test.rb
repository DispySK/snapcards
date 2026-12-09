require "test_helper"

class DemoDeckTest < ActiveSupport::TestCase
  test "copies the demo deck to a visitor" do
    deck = DemoDeck.copy_to("visitor-1")

    assert_equal "visitor-1", deck.owner_token
    assert_equal "Demo: How the web works", deck.title
    assert_equal 10, deck.cards.count
    assert_equal 5, deck.quiz_questions.count
  end

  test "is off unless DEMO_DECK is 1" do
    ENV.delete("DEMO_DECK")
    assert_not DemoDeck.enabled?

    ENV["DEMO_DECK"] = "1"
    assert DemoDeck.enabled?
  ensure
    ENV.delete("DEMO_DECK")
  end
end
