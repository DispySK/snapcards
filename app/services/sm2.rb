module Sm2
  QUALITY = { "again" => 1, "hard" => 3, "good" => 4, "easy" => 5 }.freeze
  GRADES = QUALITY.keys.freeze
  MIN_EASE = 1.3
  LAPSE_DELAY = 10.minutes

  def self.review(ease:, interval:, reps:, lapses:, grade:, now: Time.current)
    quality = QUALITY.fetch(grade.to_s)

    if quality < 3
      return {
        ease: [ ease - 0.2, MIN_EASE ].max,
        interval: 0,
        reps: 0,
        lapses: lapses + 1,
        due_at: now + LAPSE_DELAY
      }
    end

    reps += 1
    days =
      case reps
      when 1 then 1
      when 2 then 3
      else (interval * ease).round
      end
    days = (days * 1.3).round if grade.to_s == "easy"

    gap = 5 - quality
    ease = [ ease + (0.1 - gap * (0.08 + gap * 0.02)), MIN_EASE ].max

    { ease: ease, interval: days, reps: reps, lapses: lapses, due_at: now + days.days }
  end
end
