class QuizBuilder
  DEFAULT_COUNT = 12
  MAX_WRITE_LENGTH = 60

  def initialize(cards:, questions:, random: Random.new)
    @cards = cards
    @questions = questions
    @random = random
  end

  def build(count: DEFAULT_COUNT)
    items = @questions.map { |question| ai_item(question) }
    shuffled(@cards).each do |card|
      item = card_item(card)
      items << item if item
    end
    shuffled(items).first(count)
  end

  private

  def ai_item(question)
    order = shuffled((0...question.options.size).to_a)
    {
      "kind" => "mc",
      "prompt" => question.question,
      "options" => order.map { |i| question.options[i] },
      "answer_index" => order.index(question.answer_index),
      "answer_text" => question.options[question.answer_index],
      "explanation" => question.explanation,
      "question_id" => question.id
    }
  end

  def card_item(card)
    others = @cards.reject { |other| other.id == card.id || other.back == card.back }
    roll = @random.rand

    if roll < 0.4
      choice_item(card, others) || true_false_item(card, others) || write_item(card)
    elsif roll < 0.7
      true_false_item(card, others) || write_item(card)
    else
      write_item(card) || choice_item(card, others)
    end
  end

  def choice_item(card, others)
    correct = card.back
    pool = others.map(&:back).uniq - [ correct ]
    return nil if pool.size < 3

    options = shuffled([ correct, *shuffled(pool).first(3) ])
    {
      "kind" => "mc",
      "prompt" => card.front,
      "options" => options,
      "answer_index" => options.index(correct),
      "answer_text" => correct,
      "card_id" => card.id
    }
  end

  def true_false_item(card, others)
    return nil if others.empty?

    is_true = @random.rand < 0.5
    {
      "kind" => "tf",
      "prompt" => card.front,
      "statement" => is_true ? card.back : shuffled(others).first.back,
      "options" => %w[True False],
      "answer_index" => is_true ? 0 : 1,
      "answer_text" => card.back,
      "card_id" => card.id
    }
  end

  def write_item(card)
    return nil if card.back.length > MAX_WRITE_LENGTH

    { "kind" => "write", "prompt" => card.front, "answer_text" => card.back, "card_id" => card.id }
  end

  def shuffled(list)
    list.shuffle(random: @random)
  end
end
