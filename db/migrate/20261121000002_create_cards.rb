class CreateCards < ActiveRecord::Migration[8.0]
  def change
    create_table :cards do |t|
      t.references :deck, null: false, foreign_key: true
      t.text :front, null: false
      t.text :back, null: false
      t.float :ease, null: false, default: 2.5
      t.integer :interval, null: false, default: 0
      t.integer :reps, null: false, default: 0
      t.integer :lapses, null: false, default: 0
      t.datetime :due_at, null: false
      t.timestamps
    end
    add_index :cards, %i[deck_id due_at]
  end
end
