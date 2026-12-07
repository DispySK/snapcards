Rails.application.configure do
  settings = config.x.snapcards

  settings.gemini_api_key = ENV["GEMINI_API_KEY"].to_s.strip
  settings.gemini_model = ENV.fetch("GEMINI_MODEL", "gemini-3.5-flash-lite")
  settings.daily_scans_per_owner = Integer(ENV.fetch("DAILY_SCANS_PER_OWNER", "3"))
  settings.daily_scans_global = Integer(ENV.fetch("DAILY_SCANS_GLOBAL", "300"))
  settings.max_upload_bytes = Integer(ENV.fetch("MAX_UPLOAD_MB", "5")) * 1024 * 1024
end
