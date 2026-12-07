require "net/http"
require "json"
require "base64"

class GeminiClient
  class Error < StandardError; end
  class NoStudyContent < Error; end

  BASE_URL = "https://generativelanguage.googleapis.com/v1beta".freeze
  NETWORK_ERRORS = [
    SocketError, Timeout::Error, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError
  ].freeze

  def self.from_config
    settings = Rails.configuration.x.snapcards
    new(api_key: settings.gemini_api_key, model: settings.gemini_model)
  end

  def initialize(api_key:, model:, base_url: BASE_URL, timeout: 60)
    @api_key = api_key
    @model = model
    @base_url = base_url
    @timeout = timeout
  end

  def make_deck(bytes, mime_type, language: "auto")
    raise Error, "GEMINI_API_KEY is missing. Add it to .env and restart the server." if @api_key.blank?

    code, raw = post_json(endpoint, request_body(bytes, mime_type, language))
    clean(parse(code, raw))
  end

  private

  def endpoint
    URI("#{@base_url}/models/#{@model}:generateContent")
  end

  def request_body(bytes, mime_type, language)
    {
      systemInstruction: { parts: [ { text: ScanPrompt::SYSTEM } ] },
      contents: [ {
        parts: [
          { inlineData: { mimeType: mime_type, data: Base64.strict_encode64(bytes) } },
          { text: ScanPrompt.user_text(language) }
        ]
      } ],
      generationConfig: {
        temperature: 0.4,
        responseMimeType: "application/json",
        responseJsonSchema: ScanPrompt::SCHEMA
      }
    }
  end

  def post_json(uri, body)
    request = Net::HTTP::Post.new(uri, "Content-Type" => "application/json", "x-goog-api-key" => @api_key)
    request.body = body.to_json
    response = Net::HTTP.start(
      uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 10, read_timeout: @timeout
    ) { |http| http.request(request) }
    [ response.code.to_i, response.body.to_s ]
  rescue *NETWORK_ERRORS => e
    raise Error, "Could not reach Gemini (#{e.class})"
  end

  def parse(code, raw)
    unless (200..299).cover?(code)
      Rails.logger&.error("[gemini] HTTP #{code}: #{raw[0, 500]}")
      raise Error, "Gemini returned HTTP #{code}"
    end

    payload = JSON.parse(raw)
    parts = payload.dig("candidates", 0, "content", "parts") || []
    text = parts.filter_map { |part| part["text"] }.join
    raise Error, "Gemini returned no text (blocked or empty answer)" if text.blank?

    JSON.parse(text)
  rescue JSON::ParserError
    raise Error, "Gemini returned invalid JSON"
  end

  def clean(data)
    raise Error, "Gemini returned an unexpected answer" unless data.is_a?(Hash)

    cards = Array(data["cards"]).filter_map do |card|
      next unless card.is_a?(Hash)

      front = card["front"].to_s.strip
      back = card["back"].to_s.strip
      { "front" => front, "back" => back } if front.present? && back.present?
    end
    raise NoStudyContent if cards.empty?

    quiz = Array(data["quiz"]).filter_map do |item|
      next unless item.is_a?(Hash)

      question = item["question"].to_s.strip
      options = Array(item["options"]).map { |option| option.to_s.strip }
      index = item["answer_index"]
      valid = question.present? && options.size >= 2 && options.all?(&:present?) &&
              index.is_a?(Integer) && index.between?(0, options.size - 1)
      next unless valid

      { "question" => question, "options" => options, "answer_index" => index,
        "explanation" => item["explanation"].to_s.strip }
    end

    {
      "title" => data["title"].to_s.strip.truncate(120).presence || "Untitled deck",
      "cards" => cards,
      "quiz" => quiz
    }
  end
end
