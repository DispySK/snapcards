class Card < ApplicationRecord
  belongs_to :deck

  validates :front, :back, presence: true
  before_validation :set_first_due_date, on: :create

  scope :due, -> { where(due_at: ..Time.current) }

  def status
    if reps.zero? && lapses.zero? && interval.zero?
      :fresh
    elsif interval >= Deck::KNOWN_AFTER_DAYS
      :known
    else
      :learning
    end
  end

  def review!(grade)
    update!(Sm2.review(ease: ease, interval: interval, reps: reps, lapses: lapses, grade: grade))
  end

  private

  def set_first_due_date
    self.due_at ||= Time.current
  end
end
