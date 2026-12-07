class DecksController < ApplicationController
  def index
    @decks = current_decks.includes(:cards)
  end

  def show
    @deck = find_deck(params[:id])
    @stats = @deck.stats
    @weak_cards = @deck.weak_cards
  end

  def update
    deck = find_deck(params[:id])
    if deck.update(deck_params)
      redirect_to deck, status: :see_other
    else
      redirect_to deck, alert: deck.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    find_deck(params[:id]).destroy
    redirect_to root_path, notice: "Deck deleted.", status: :see_other
  end

  private

  def deck_params
    params.require(:deck).permit(:title)
  end
end
