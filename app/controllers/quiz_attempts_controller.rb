class QuizAttemptsController < ApplicationController
  before_action :set_deck
  before_action :set_attempt, only: %i[show update advance]

  def create
    attempt = QuizAttempt.start_for(@deck)
    if attempt
      redirect_to deck_quiz_attempt_path(@deck, attempt), status: :see_other
    else
      redirect_to @deck, alert: "Add some cards before taking a quiz.", status: :see_other
    end
  end

  def show
  end

  def update
    @attempt.answer!(choice: params[:choice], typed: params[:typed])
    redirect_to deck_quiz_attempt_path(@deck, @attempt), status: :see_other
  end

  def advance
    @attempt.advance!
    redirect_to deck_quiz_attempt_path(@deck, @attempt), status: :see_other
  end

  private

  def set_deck
    @deck = find_deck(params[:deck_id])
  end

  def set_attempt
    @attempt = @deck.quiz_attempts.find(params[:id])
  end
end
