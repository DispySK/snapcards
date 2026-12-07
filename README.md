# Snapcards

Take a photo or PDF of your notes and get a deck of flashcards and a quiz.
Then study the cards with spaced repetition

Built with **Ruby on Rails 8**, **Hotwire** (Turbo + Stimulus), **SQLite** and the **Google Gemini API**.

## What it does

1. **Scan:** upload a photo (JPG, PNG, WebP, HEIC) or a PDF of your notes.
2. **Generate:** Gemini reads the page and returns flashcards and quiz questions.
3. **Study:** flip the cards and grade yourself (Again / Hard / Good / Easy). The SM-2 algorithm decides when you see each card again.
4. **Quiz:** answer multiple-choice and typed questions about the same material.

## How the code is organised

```
Browser ──► config/routes.rb ──► controller ──► model / service ──► view (ERB)
```

| Folder                       | What lives there                                                                                                                                                |
| ---------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `app/models`                 | `Deck` has many `Card`s and `QuizQuestion`s, plus `QuizAttempt`, `ScanLog` and `StudyQueue`                                                                     |
| `app/controllers`            | `decks`, `scans`, `cards`, `studies`, `quiz_attempts`                                                                                                           |
| `app/services`               | Plain Ruby classes: `GeminiClient` (API call), `ScanPrompt` (the prompt), `Sm2` (spaced repetition), `QuizBuilder`, `AnswerMatcher`, `ScanQuota` (daily limits) |
| `app/javascript/controllers` | Small Stimulus controllers (upload preview, card flip, auto-submit)                                                                                             |
| `test/`                      | Model, service and controller tests (Minitest)                                                                                                                  |

Some design choices:

- **No accounts yet.** Each visitor gets a signed cookie (`owner_token`) and only sees their own decks.
- **Daily scan limits** per visitor and for the whole app, so the Gemini key can't be abused.
- **The Gemini API key stays in `.env`** and is never committed.

## Run it locally

You need Ruby (see `.ruby-version`) and a [Gemini API key](https://aistudio.google.com/apikey).

```bash
git clone https://github.com/DispySK/snapcards.git
cd snapcards
bundle install
cp .env.example .env      # then put your GEMINI_API_KEY in .env
bin/rails db:prepare
bin/rails server          # open http://localhost:3000
```

Run the tests and checks:

```bash
bin/rails test
bin/rubocop
bin/brakeman
```

## Roadmap

- [ ] User accounts (Rails 8 authentication)
- [ ] Run the Gemini call in a background job and stream the result with Turbo Streams
- [ ] System tests in a real browser
- [ ] Deploy a live demo
