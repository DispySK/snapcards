class DemoDeck
  PATH = Rails.root.join("db/demo_deck.yml")

  def self.enabled?
    ENV["DEMO_DECK"] == "1"
  end

  def self.copy_to(owner_token)
    Deck.create_from_scan!(owner_token: owner_token, data: YAML.load_file(PATH))
  end
end
