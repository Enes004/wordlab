# LexiStep architecture

Phase 1 establishes the Android Flutter project, app entry point, Material 3 theme and a verified starting screen. The data flow below describes the planned application.

```mermaid
flowchart LR
    UI["Screens and reusable widgets"] --> VM["ChangeNotifier view models"]
    VM --> Repo["Repositories"]
    VM --> Algo["Dart algorithms"]
    VM --> TTS["Pronunciation service"]
    Repo --> DB["Database setup and migrations"]
    DB --> SQLite[("SQLite")]
    Seed["Bundled vocabulary JSON"] --> DB
    VM -. "Provider rebuilds listening widgets" .-> UI
```

| Folder | Responsibility |
| --- | --- |
| `lib/screens/` | Compose page layouts, handle user input and route with Navigator. |
| `lib/widgets/` | Share cards, progress indicators and loading, error and empty states. |
| `lib/viewmodels/` | Expose screen data and actions. Notify listeners when state changes. |
| `lib/models/` | Represent words, categories, progress, review events and settings. |
| `lib/repositories/` | Read and write domain records. Own queries and map database rows to models. |
| `lib/database/` | Open SQLite, enable foreign keys, apply migrations and import vocabulary. |
| `lib/algorithms/` | Schedule reviews and build and score quizzes with plain Dart. |
| `lib/services/` | Wrap platform features such as English pronunciation. |
| `lib/theme/` | Define shared Material 3 light and dark themes. |

## Data flow

1. A user rates a flashcard. The screen passes the word ID and rating to its view model.
2. The view model asks the Dart scheduling algorithm to calculate the next due date from the current progress, rating and review time.
3. The repository saves the new progress and inserts a review event in one SQLite transaction.
4. The view model updates its state after the transaction succeeds. Provider rebuilds the widgets that listen to it. The dashboard and statistics read persisted activity when refreshed.

View models expose loading, error and empty states so screens can render the result of each action. Keep form controllers and flashcard animation state in widgets. Place reusable decisions such as quiz scoring in plain Dart so they can be tested without launching Flutter.

## Local storage

Each word belongs to a category and can have one progress row and many review events. Store profile settings locally so the app can restore the daily target and theme after restart. Store event timestamps in UTC and convert local calendar day boundaries to UTC before querying daily totals.

Use stable seed identifiers and transactional, versioned imports so reopening the app cannot duplicate entries or overwrite user edits. Bundle the vocabulary JSON with the app. SQLite supplies the dashboard and statistics offline. Pronunciation uses the device's installed English speech engine and voice, and the UI can surface speech errors.
