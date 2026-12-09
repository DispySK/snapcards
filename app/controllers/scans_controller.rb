class ScansController < ApplicationController
  ALLOWED_TYPES = %w[image/jpeg image/png image/webp image/heic image/heif application/pdf].freeze
  LANGUAGES = %w[auto en nl].freeze

  SCAN_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

  # This will count scans per ip address instead of cookies, for security reasons.
  rate_limit to: 5, within: 1.hour, only: :create, store: SCAN_LIMIT_STORE,
    by: -> { request.headers["CF-Connecting-IP"].presence || request.remote_ip },
    with: -> { redirect_to new_scan_path, alert: "Too many scans from your network. Try again in an hour." }

  def new
  end

  def create
    upload = params[:photo]
    language = params[:language].presence || "auto"

    if (error = upload_error(upload, language))
      return redirect_to new_scan_path, alert: error
    end

    quota = ScanQuota.new(owner_token)
    reservation = quota.reserve!

    begin
      data = GeminiClient.from_config.make_deck(upload.read, upload.content_type, language: language)
      deck = Deck.create_from_scan!(owner_token: owner_token, data: data)
      redirect_to deck, notice: "Deck ready: #{deck.title}"
    rescue GeminiClient::NoStudyContent
      quota.release(reservation)
      redirect_to new_scan_path, alert: "Couldn't find readable study content. Try a sharper, closer photo."
    rescue GeminiClient::Error, ActiveRecord::RecordInvalid => e
      quota.release(reservation)
      Rails.logger.error("[scan] #{e.class}: #{e.message}")
      redirect_to new_scan_path, alert: friendly_message(e)
    end
  rescue ScanQuota::LimitReached => e
    redirect_to new_scan_path, alert: e.message
  end

  private

  def upload_error(upload, language)
    return "Choose a photo or PDF first." unless upload.respond_to?(:read)
    return "Unsupported language." unless LANGUAGES.include?(language)
    return "Upload a photo (JPG, PNG, WebP, HEIC) or a PDF." unless ALLOWED_TYPES.include?(upload.content_type)

    max = Rails.configuration.x.snapcards.max_upload_bytes
    "File too large (max #{max / 1.megabyte} MB)." if upload.size > max
  end

  def friendly_message(error)
    if error.message.include?("GEMINI_API_KEY")
      error.message
    else
      "The AI service had a problem. Please try again."
    end
  end
end
