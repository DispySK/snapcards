require "test_helper"

class QuizBuilderTest < ActiveSupport::TestCase
  FakeCard = Struct.new(:id, :front, :back)
  FakeQuestion = Struct.new(:id, :question, :options, :answer_index, :explanation)

  def cards(count = 8)
    (1..count).map { |i| FakeCard.new(i, "Question #{i}", "Answer #{i}") }
  end

  def questions
    [ FakeQuestion.new(1, "Pick B", %w[A B C D], 1, "Because B."),
     FakeQuestion.new(2, "Pick D", %w[A B C D], 3, "Because D.") ]
  end

  def build(cards: self.cards, questions: self.questions, seed: 1, **options)
    QuizBuilder.new(cards: cards, questions: questions, random: Random.new(seed)).build(**options)
  end

  test "builds at most the requested number of questions" do
    assert_equal 12, build(cards: cards(15)).size
    assert_equal 5, build(count: 5).size
  end

  test "builds one item per card and question when there are fewer than requested" do
    assert_equal 10, build.size
  end

  test "every multiple choice item points at its correct answer" do
    20.times do |seed|
      build(seed: seed).select { |i| i["kind"] != "write" && i["kind"] != "tf" }.each do |item|
        assert_equal item["answer_text"], item["options"][item["answer_index"]]
        assert_equal item["options"].uniq, item["options"]
      end
    end
  end

  test "AI questions keep their right answer after shuffling" do
    items = build(count: 50).select { |i| i["question_id"] }
    assert_equal 2, items.size
    assert_equal "B", items.find { |i| i["prompt"] == "Pick B" }.then { |i| i["options"][i["answer_index"]] }
    assert_equal "D", items.find { |i| i["prompt"] == "Pick D" }.then { |i| i["options"][i["answer_index"]] }
  end

  test "mixes the question types" do
    kinds = (0..10).flat_map { |seed| build(seed: seed).map { |i| i["kind"] } }.uniq
    assert_equal %w[mc tf write], kinds.sort
  end

  test "true/false items say whether the statement is the real answer" do
    (0..10).flat_map { |seed| build(seed: seed) }.select { |i| i["kind"] == "tf" }.each do |item|
      real = item["statement"] == item["answer_text"]
      assert_equal real, item["answer_index"].zero?
      assert_equal %w[True False], item["options"]
    end
  end

  test "different seeds give different quizzes" do
    assert_not_equal build(seed: 1).map { |i| i["prompt"] }, build(seed: 2).map { |i| i["prompt"] }
  end

  test "a single short card still makes a typed question" do
    items = build(cards: cards(1), questions: [], count: 5)
    assert_equal [ "write" ], items.map { |i| i["kind"] }
  end

  test "long answers are never typed questions" do
    long = [ FakeCard.new(1, "Q", "x" * 80) ]
    assert_empty build(cards: long, questions: [])
  end

  test "nothing to quiz on gives an empty quiz" do
    assert_empty build(cards: [], questions: [])
  end

  test "items can be stored as JSON" do
    items = build
    assert_equal items, JSON.parse(items.to_json)
  end
end
