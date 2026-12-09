require "test_helper"
require "minitest/mock"

class FlowTest < ActionDispatch::IntegrationTest
  FakeGemini = Struct.new(:result) do
    def make_deck(_bytes, _mime_type, language: "auto")
      raise result if result.is_a?(Class) && result <= StandardError

      result
    end
  end

  SCAN_DATA = {
    "title" => "Guitar gear",
    "cards" => [
      { "front" => "What is a pedal for?", "back" => "Changing the sound" },
      { "front" => "What does a capo do?", "back" => "Raises the pitch" },
      { "front" => "What are strings made of?", "back" => "Steel or nylon" },
      { "front" => "What is a pick?", "back" => "A small plectrum" },
      { "front" => "What is a fret?", "back" => "A metal strip on the neck" }
    ],
    "quiz" => [ { "question" => "Which is a pedal effect?", "options" => %w[Reverb Capo Pick Strap],
                 "answer_index" => 0, "explanation" => "Reverb is an effect." } ]
  }.freeze

  setup { ScansController::SCAN_LIMIT_STORE.clear }

  def png
    Rack::Test::UploadedFile.new(StringIO.new("not really a png"), "image/png", original_filename: "notes.png")
  end

  def scan(result = SCAN_DATA, file: png, language: "en")
    GeminiClient.stub(:from_config, FakeGemini.new(result)) do
      post scans_path, params: { photo: file, language: language }
    end
  end

  test "the empty home page invites you to scan" do
    get root_path
    assert_response :success
    assert_select "h1", /Turn a page of notes into/
  end

test "with DEMO_DECK on, a new visitor gets the demo deck once" do
  ENV["DEMO_DECK"] = "1"
  get root_path
  assert_select "body", /Demo: How the web works/

  get root_path
  assert_equal 1, Deck.where(title: "Demo: How the web works").count
ensure
  ENV.delete("DEMO_DECK")
end

  test "scanning creates a deck and shows it" do
    scan
    deck = Deck.last
    assert_redirected_to deck_path(deck)
    follow_redirect!

    assert_response :success
    assert_select "input.hero-title[value=?]", "Guitar gear"
    assert_select ".card-row", 5
    assert_select "form[action=?]", deck_study_path(deck)
    assert_select "form[action=?]", deck_quiz_attempts_path(deck)

    get root_path
    assert_select ".deck-tile .item-title", "Guitar gear"
    assert_select ".badge", "5 due"
  end

  test "bad uploads are refused with a message" do
    scan(file: Rack::Test::UploadedFile.new(StringIO.new("hi"), "text/plain", original_filename: "x.txt"))
    assert_redirected_to new_scan_path
    assert_match "Upload a photo", flash[:alert]

    post scans_path, params: { language: "en" }
    assert_match "Choose a photo", flash[:alert]

    scan(language: "fr")
    assert_match "Unsupported language", flash[:alert]
    assert_equal 0, Deck.count
  end

  test "an oversized upload is refused" do
    settings = Rails.configuration.x.snapcards
    original = settings.max_upload_bytes
    settings.max_upload_bytes = 4
    scan
    assert_match "File too large", flash[:alert]
  ensure
    settings.max_upload_bytes = original
  end

  test "an AI failure shows a friendly message and gives the scan back" do
    scan(GeminiClient::Error)
    assert_redirected_to new_scan_path
    assert_match "AI service had a problem", flash[:alert]
    assert_equal 0, ScanLog.count
    assert_equal 0, Deck.count
  end

  test "unreadable notes show a helpful message and give the scan back" do
    scan(GeminiClient::NoStudyContent)
    assert_match "Couldn't find readable study content", flash[:alert]
    assert_equal 0, ScanLog.count
  end

  test "the daily scan limit is enforced" do
    settings = Rails.configuration.x.snapcards
    original = settings.daily_scans_per_owner
    settings.daily_scans_per_owner = 1

    scan
    assert_redirected_to deck_path(Deck.last)
    scan
    assert_redirected_to new_scan_path
    assert_match "Daily limit reached", flash[:alert]
    assert_equal 1, Deck.count
  ensure
    settings.daily_scans_per_owner = original
  end

  test "one IP can't scan more than 5 times an hour, even with new cookies" do
    5.times do
      reset!
      scan
      assert_redirected_to deck_path(Deck.last)
    end

    reset!
    scan
    assert_redirected_to new_scan_path
    assert_match "Too many scans", flash[:alert]
    assert_equal 5, ScanLog.count
  end

  test "behind Cloudflare, each visitor IP gets its own scan limit" do
    5.times do
      reset!
      GeminiClient.stub(:from_config, FakeGemini.new(SCAN_DATA)) do
        post scans_path, params: { photo: png, language: "en" }, headers: { "CF-Connecting-IP" => "1.1.1.1" }
      end
    end

    reset!
    GeminiClient.stub(:from_config, FakeGemini.new(SCAN_DATA)) do
      post scans_path, params: { photo: png, language: "en" }, headers: { "CF-Connecting-IP" => "2.2.2.2" }
    end
    assert_redirected_to deck_path(Deck.last)
  end

  test "studying a card schedules it and moves on" do
    scan
    deck = Deck.last

    post deck_study_path(deck)
    assert_redirected_to deck_study_path(deck)
    follow_redirect!
    assert_select ".prompt", 1
    assert_select "button[name=grade]", 4
    card_id = css_select("input[name=card_id]").first["value"]

    patch deck_study_path(deck), params: { grade: "good", card_id: card_id }
    assert_redirected_to deck_study_path(deck)
    assert_equal 1, Card.find(card_id).reps

    patch deck_study_path(deck), params: { grade: "good", card_id: card_id }
    assert_equal 1, Card.find(card_id).reps
    assert_equal 4, deck.cards.due.count
  end

  test "forgetting a card makes it a weak spot, and finishing shows the done screen" do
    scan
    deck = Deck.last
    post deck_study_path(deck)

    5.times do
      follow_redirect!
      card_id = css_select("input[name=card_id]").first["value"]
      patch deck_study_path(deck), params: { grade: "good", card_id: card_id }
    end
    follow_redirect!
    assert_select "h1", "All done"

    first = deck.cards.first
    first.review!("again")
    get deck_path(deck)
    assert_select ".badge-bad", "Missed 1x"
  end

  test "study without starting a session goes back to the deck" do
    scan
    deck = Deck.last
    get deck_study_path(deck)
    assert_redirected_to deck_path(deck)
  end

  test "taking a quiz: answer, get feedback, continue, finish" do
    scan
    deck = Deck.last

    post deck_quiz_attempts_path(deck)
    attempt = QuizAttempt.last
    assert_redirected_to deck_quiz_attempt_path(deck, attempt)

    guard = 0
    until attempt.reload.finished?
      guard += 1
      flunk "quiz never finished" if guard > 30

      get deck_quiz_attempt_path(deck, attempt)
      assert_response :success
      assert_select ".qcard"

      item = attempt.current
      params = item["kind"] == "write" ? { typed: item["answer_text"] } : { choice: item["answer_index"] }
      patch deck_quiz_attempt_path(deck, attempt), params: params
      follow_redirect!
      assert_select ".feedback.good", 1

      patch advance_deck_quiz_attempt_path(deck, attempt)
    end

    get deck_quiz_attempt_path(deck, attempt)
    assert_select "h1", /#{attempt.total} of #{attempt.total} right first time/
  end

  test "a wrong quiz answer shows the right one" do
    scan
    deck = Deck.last
    post deck_quiz_attempts_path(deck)
    attempt = QuizAttempt.last
    item = attempt.current
    params = item["kind"] == "write" ? { typed: "zzzzzz" } : { choice: (item["answer_index"] + 1) % item["options"].size }

    patch deck_quiz_attempt_path(deck, attempt), params: params
    follow_redirect!
    assert_select ".feedback.bad", /Answer: /
  end

  test "renaming the deck and editing cards" do
    scan
    deck = Deck.last

    patch deck_path(deck), params: { deck: { title: "Renamed" } }
    assert_equal "Renamed", deck.reload.title

    patch deck_path(deck), params: { deck: { title: " " } }
    assert_equal "Renamed", deck.reload.title

    card = deck.cards.first
    get edit_deck_card_path(deck, card)
    assert_response :success
    assert_select "turbo-frame[id=?]", "card_#{card.id}"

    patch deck_card_path(deck, card), params: { card: { front: "Edited?", back: "Yes" } }
    assert_redirected_to deck_path(deck)
    assert_equal "Edited?", card.reload.front

    patch deck_card_path(deck, card), params: { card: { front: "", back: "Yes" } }
    assert_response :unprocessable_entity

    assert_difference -> { deck.cards.count }, -1 do
      delete deck_card_path(deck, card)
    end

    assert_difference -> { deck.cards.count }, +1 do
      post deck_cards_path(deck)
    end
  end

  test "deleting a deck" do
    scan
    deck = Deck.last
    assert_difference -> { Deck.count }, -1 do
      delete deck_path(deck)
    end
    assert_redirected_to root_path
  end

  test "you cannot open somebody else's deck" do
    scan
    deck = Deck.last

    reset!
    get deck_path(deck)
    assert_response :not_found
    patch deck_path(deck), params: { deck: { title: "Hacked" } }
    assert_response :not_found
    assert_equal "Guitar gear", deck.reload.title

    get root_path
    assert_select "h1", /Turn a page of notes into/
  end
end
