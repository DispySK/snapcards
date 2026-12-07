class StudyQueue
  KEY = "study".freeze
  MAX_CARDS = 100

  def initialize(session, deck)
    @session = session
    @deck = deck
  end

  def active?
    state.present?
  end

  def start!(all: false)
    cards = all ? @deck.cards.to_a.shuffle : @deck.due_cards.to_a
    ids = cards.first(MAX_CARDS).map(&:id)
    save("deck_id" => @deck.id, "ids" => ids, "total" => ids.size, "reviewed" => 0)
  end

  def current_card
    ids = state&.fetch("ids", nil) || []
    ids.each do |id|
      card = @deck.cards.find_by(id: id)
      return card if card
    end
    nil
  end

  def answered!(card, grade)
    return unless active?

    ids = state["ids"].dup
    ids.delete_at(ids.index(card.id)) if ids.include?(card.id)
    reviewed = state["reviewed"]

    if grade.to_s == "again"
      ids << card.id
    else
      reviewed += 1
    end

    save(state.merge("ids" => ids, "reviewed" => reviewed))
  end

  def total
    state&.fetch("total", 0) || 0
  end

  def reviewed
    state&.fetch("reviewed", 0) || 0
  end

  def percent
    total.zero? ? 0 : [ reviewed * 100.0 / total, 100 ].min
  end

  private

  def state
    data = @session[KEY]
    data if data.is_a?(Hash) && data["deck_id"] == @deck.id
  end

  def save(new_state)
    @session[KEY] = new_state
  end
end
