class CreateQuizAttempts < ActiveRecord::Migration[8.0]
  def change
    create_table :quiz_attempts do |t|
      t.references :deck, null: false, foreign_key: true
      t.json :items, null: false, default: []
      t.integer :position, null: false, default: 0
      t.integer :total, null: false, default: 0
      t.integer :score, null: false, default: 0
      t.integer :streak, null: false, default: 0
      t.timestamps
    end
  end
end
