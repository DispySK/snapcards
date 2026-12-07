ActiveRecord::Schema[8.1].define(version: 2026_11_21_000005) do
  create_table "cards", force: :cascade do |t|
    t.integer "deck_id", null: false
    t.text "front", null: false
    t.text "back", null: false
    t.float "ease", default: 2.5, null: false
    t.integer "interval", default: 0, null: false
    t.integer "reps", default: 0, null: false
    t.integer "lapses", default: 0, null: false
    t.datetime "due_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deck_id", "due_at"], name: "index_cards_on_deck_id_and_due_at"
    t.index ["deck_id"], name: "index_cards_on_deck_id"
  end

  create_table "decks", force: :cascade do |t|
    t.string "owner_token", null: false
    t.string "title", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_token"], name: "index_decks_on_owner_token"
  end

  create_table "quiz_attempts", force: :cascade do |t|
    t.integer "deck_id", null: false
    t.json "items", default: [], null: false
    t.integer "position", default: 0, null: false
    t.integer "total", default: 0, null: false
    t.integer "score", default: 0, null: false
    t.integer "streak", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deck_id"], name: "index_quiz_attempts_on_deck_id"
  end

  create_table "quiz_questions", force: :cascade do |t|
    t.integer "deck_id", null: false
    t.text "question", null: false
    t.json "options", default: [], null: false
    t.integer "answer_index", null: false
    t.text "explanation"
    t.integer "misses", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["deck_id"], name: "index_quiz_questions_on_deck_id"
  end

  create_table "scan_logs", force: :cascade do |t|
    t.string "owner_token", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_scan_logs_on_created_at"
    t.index ["owner_token", "created_at"], name: "index_scan_logs_on_owner_token_and_created_at"
  end

  add_foreign_key "cards", "decks"
  add_foreign_key "quiz_attempts", "decks"
  add_foreign_key "quiz_questions", "decks"
end
