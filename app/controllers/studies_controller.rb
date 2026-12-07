class StudiesController < ApplicationController
  before_action :set_deck
  before_action :set_queue

  def create
    @queue.start!(all: params[:all] == "1")
    redirect_to deck_study_path(@deck), status: :see_other
  end

  def show
    return redirect_to(@deck) unless @queue.active?

    @card = @queue.current_card
  end

  def update
    card = @queue.current_card
    grade = params[:grade].to_s

    if card && card.id.to_s == params[:card_id].to_s && Sm2::GRADES.include?(grade)
      card.review!(grade)
      @queue.answered!(card, grade)
    end

    redirect_to deck_study_path(@deck), status: :see_other
  end

  private

  def set_deck
    @deck = find_deck(params[:deck_id])
  end

  def set_queue
    @queue = StudyQueue.new(session, @deck)
  end
end
