class Deck < ApplicationRecord
  KNOWN_AFTER_DAYS = 7

  has_many :cards, -> { order(:id) }, dependent: :destroy
  has_many :quiz_questions, dependent: :destroy
  has_many :quiz_attempts, dependent: :destroy

  validates :owner_token, presence: true
  validates :title, presence: true, length: { maximum: 120 }

  scope :owned_by, ->(token) { where(owner_token: token).order(created_at: :desc, id: :desc) }

  def self.create_from_scan!(owner_token:, data:)
    transaction do
      deck = create!(owner_token: owner_token, title: data.fetch("title"))
      deck.cards.create!(data.fetch("cards").map { |c| { front: c["front"], back: c["back"] } })
      deck.quiz_questions.create!(
        data.fetch("quiz").map do |q|
          { question: q["question"], options: q["options"],
            answer_index: q["answer_index"], explanation: q["explanation"] }
        end
      )
      deck
    end
  end

  def due_cards
    cards.due.reorder(:due_at)
  end

  def weak_cards(limit = 3)
    cards.where("lapses > 0").reorder(lapses: :desc, id: :asc).limit(limit)
  end

  def stats
    now = Time.current
    counts = { fresh: 0, learning: 0, known: 0, due: 0, weak: 0 }

    cards.each do |card|
      counts[card.status] += 1
      counts[:due] += 1 if card.due_at <= now
      counts[:weak] += 1 if card.lapses.positive?
    end

    counts.merge(total: cards.size)
  end
end
