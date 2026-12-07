class QuizQuestion < ApplicationRecord
  belongs_to :deck

  validates :question, presence: true
  validate :answer_index_points_at_an_option

  private

  def answer_index_points_at_an_option
    return if options.is_a?(Array) && options.size >= 2 && answer_index&.between?(0, options.size - 1)

    errors.add(:answer_index, "must point at one of the options")
  end
end
