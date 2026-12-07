class CreateQuizQuestions < ActiveRecord::Migration[8.0]
  def change
    create_table :quiz_questions do |t|
      t.references :deck, null: false, foreign_key: true
      t.text :question, null: false
      t.json :options, null: false, default: []
      t.integer :answer_index, null: false
      t.text :explanation
      t.integer :misses, null: false, default: 0
      t.timestamps
    end
  end
end
