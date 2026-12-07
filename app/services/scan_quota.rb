class ScanQuota
  class LimitReached < StandardError; end

  def initialize(owner_token, per_owner: nil, global: nil)
    settings = Rails.configuration.x.snapcards
    @owner_token = owner_token
    @per_owner = per_owner || settings.daily_scans_per_owner
    @global = global || settings.daily_scans_global
  end

  def reserve!
    today = (Time.current.beginning_of_day..)

    raise LimitReached, "The app is busy today. Try again tomorrow." if ScanLog.where(created_at: today).count >= @global

    if ScanLog.where(owner_token: @owner_token, created_at: today).count >= @per_owner
      raise LimitReached, "Daily limit reached (#{@per_owner} scans). Come back tomorrow."
    end

    ScanLog.create!(owner_token: @owner_token)
  end

  def release(reservation)
    reservation&.destroy
  end
end
