class CardsController < ApplicationController
  before_action :set_deck
  before_action :set_card, only: %i[edit update destroy]

  def create
    @deck.cards.create!(front: "New question", back: "Answer")
    redirect_to @deck, notice: "Card added. Click Edit to change it."
  end

  def edit
  end

  def update
    if @card.update(card_params)
      redirect_to @deck, status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @card.destroy
    redirect_to @deck, status: :see_other
  end

  private

  def set_deck
    @deck = find_deck(params[:deck_id])
  end

  def set_card
    @card = @deck.cards.find(params[:id])
  end

  def card_params
    params.require(:card).permit(:front, :back)
  end
end
