class QuizAttempt < ApplicationRecord
  belongs_to :deck

  def self.start_for(deck)
    items = QuizBuilder.new(cards: deck.cards.to_a, questions: deck.quiz_questions.to_a).build
    return nil if items.empty?

    create!(deck: deck, items: items, total: items.size)
  end

  def current
    items[position]
  end

  def finished?
    current.nil?
  end

  def answered?
    current.present? && current["result"].present?
  end

  def percent
    items.empty? ? 0 : (position * 100.0 / items.size)
  end

  def answer!(choice: nil, typed: nil)
    item = current
    return false if item.nil? || item["result"].present?

    choice = Integer(choice, exception: false)
    correct =
      if item["kind"] == "write"
        return false if typed.to_s.strip.empty?

        AnswerMatcher.match?(typed, item["answer_text"])
      else
        return false if choice.nil?

        choice == item["answer_index"]
      end

    new_items = items.map(&:dup)
    new_items[position] = item.merge("result" => correct ? "right" : "wrong", "picked" => choice, "typed" => typed)

    if correct
      self.streak += 1
      self.score += 1 unless item["retry"]
    else
      self.streak = 0
      record_miss(item)
      new_items << item.merge("retry" => true) unless item["retry"]
    end

    self.items = new_items
    save!
  end

  def advance!
    update!(position: position + 1) if answered?
  end

  private

  def record_miss(item)
    deck.quiz_questions.where(id: item["question_id"]).update_all("misses = misses + 1") if item["question_id"]
    deck.cards.where(id: item["card_id"]).update_all("lapses = lapses + 1") if item["card_id"]
  end
end
