require "test_helper"

class GeminiClientTest < ActiveSupport::TestCase
  class FakeGemini < GeminiClient
    attr_reader :sent_body

    def initialize(code: 200, raw: nil, api_key: "test-key")
      super(api_key: api_key, model: "test-model")
      @code = code
      @raw = raw
    end

    private

    def post_json(uri, body)
      @sent_uri = uri
      @sent_body = body
      [ @code, @raw ]
    end
  end

  def gemini_answer(payload)
    { candidates: [ { content: { parts: [ { text: payload.to_json } ] } } ] }.to_json
  end

  def good_payload
    {
      title: "  Guitars  ",
      cards: [ { front: "Q1", back: "A1" }, { front: " ", back: "no front" }, { front: "Q2", back: "A2" } ],
      quiz: [
        { question: "Which?", options: %w[a b c d], answer_index: 2, explanation: "c" },
        { question: "Broken", options: %w[a b], answer_index: 7, explanation: "x" }
      ]
    }
  end

  test "returns cleaned data" do
    deck = FakeGemini.new(raw: gemini_answer(good_payload)).make_deck("bytes", "image/png")

    assert_equal "Guitars", deck["title"]
    assert_equal [ %w[Q1 A1], %w[Q2 A2] ], deck["cards"].map { |c| [ c["front"], c["back"] ] }
    assert_equal [ "Which?" ], deck["quiz"].map { |q| q["question"] }
  end

  test "sends the image, the prompt and the schema" do
    client = FakeGemini.new(raw: gemini_answer(good_payload))
    client.make_deck("hello", "image/png", language: "nl")
    body = client.sent_body

    inline = body[:contents][0][:parts][0][:inlineData]
    assert_equal "image/png", inline[:mimeType]
    assert_equal Base64.strict_encode64("hello"), inline[:data]
    assert_includes body[:contents][0][:parts][1][:text], "Dutch"
    assert_equal "application/json", body[:generationConfig][:responseMimeType]
    assert_equal ScanPrompt::SCHEMA, body[:generationConfig][:responseJsonSchema]
    assert_includes body[:systemInstruction][:parts][0][:text], "ONLY information"
  end

  test "raises NoStudyContent when no card is left" do
    raw = gemini_answer(title: "Empty", cards: [], quiz: [])
    assert_raises(GeminiClient::NoStudyContent) { FakeGemini.new(raw: raw).make_deck("b", "image/png") }
  end

  test "raises Error on HTTP errors, empty answers and invalid JSON" do
    assert_raises(GeminiClient::Error) { FakeGemini.new(code: 404, raw: "{}").make_deck("b", "image/png") }
    assert_raises(GeminiClient::Error) { FakeGemini.new(raw: { candidates: [] }.to_json).make_deck("b", "image/png") }
    assert_raises(GeminiClient::Error) { FakeGemini.new(raw: "not json").make_deck("b", "image/png") }
    bad_text = { candidates: [ { content: { parts: [ { text: "not json" } ] } } ] }.to_json
    assert_raises(GeminiClient::Error) { FakeGemini.new(raw: bad_text).make_deck("b", "image/png") }
  end

  test "raises a helpful Error when the API key is missing" do
    error = assert_raises(GeminiClient::Error) { FakeGemini.new(api_key: "", raw: "{}").make_deck("b", "image/png") }
    assert_includes error.message, "GEMINI_API_KEY"
  end
end
