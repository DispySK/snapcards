class ApplicationController < ActionController::Base
  before_action :ensure_owner_token

  helper_method :owner_token

  private

  def ensure_owner_token
    @owner_token = cookies.signed[:owner_token]
    return if @owner_token.present?

    @owner_token = SecureRandom.uuid
    cookies.permanent.signed[:owner_token] = { value: @owner_token, httponly: true, same_site: :lax }
    DemoDeck.copy_to(@owner_token) if DemoDeck.enabled?
  end

  def owner_token
    @owner_token
  end

  def current_decks
    Deck.owned_by(owner_token)
  end

  def find_deck(id)
    current_decks.find(id)
  end
end
