class CreateDecks < ActiveRecord::Migration[8.0]
  def change
    create_table :decks do |t|
      t.string :owner_token, null: false
      t.string :title, null: false
      t.timestamps
    end
    add_index :decks, :owner_token
  end
end
