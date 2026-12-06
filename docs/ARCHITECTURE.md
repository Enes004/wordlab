# LexiStep architecture

LexiStep uses a small Model–View–ViewModel structure. App startup opens one SQLite connection, loads the initial state and supplies the learning view model above the Navigator. A quiz creates its own view model for the lifetime of its route.

```mermaid
flowchart LR
    Init["main.dart / FutureBuilder"] --> DB["AppDatabase"]
    Seed["Bundled vocabulary.tsv"] --> DB
    DB --> SQLite[("SQLite")]
    Init --> P["ChangeNotifierProvider"]
    P --> LVM["LearningViewModel"]
    UI["Screens and widgets"] -->|user actions| LVM
    UI -->|"answer / advance"| QVM["QuizViewModel"]
    LVM --> Quiz["Dart quiz builder"]
    QVM --> Quiz
    LVM --> Repo["LearningRepository"]
    Repo --> Scheduler["Dart review scheduler"]
    Repo --> SQLite
    LVM -. "notifyListeners" .-> UI
    QVM -. "notifyListeners" .-> UI
    UI --> TTS["PronunciationService"]
    TTS --> Voice["Android offline English voice"]
```

| Folder | Responsibility |
| --- | --- |
| `lib/screens/` | Compose pages, validate forms and route with Navigator. |
| `lib/widgets/` | Share cards, status states, and pronunciation controls. |
| `lib/viewmodels/` | Own application state and actions. Notify listening widgets when state changes. |
| `lib/models/` | Represent words, categories, profile preferences and statistics. |
| `lib/repositories/` | Execute parameterized queries and transactions, and map SQLite rows to Dart values. |
| `lib/database/` | Open the file, enable foreign keys, and create and seed version 1. |
| `lib/algorithms/` | Generate quiz questions and scores, and calculate review intervals in plain Dart. |
| `lib/services/` | Select an Android offline English voice and speak text through `flutter_tts`. |
| `lib/theme/` | Define Material 3 light and dark themes from a shared seed color. |
| `assets/data/` | Bundle the English–Turkish vocabulary. |
| `test/` | Exercise Dart logic, real SQLite through FFI, and Flutter routes and forms. |

## Reviewing a flashcard

```mermaid
sequenceDiagram
    actor Student
    participant Card as FlashcardScreen
    participant VM as LearningViewModel
    participant Repo as LearningRepository
    participant DB as SQLite
    Student->>Card: Reveal meaning and rate Hard
    Card->>VM: rate(wordId, hard)
    VM->>Repo: recordReview(wordId, rating, now)
    Repo->>DB: Begin transaction and read previous interval
    Repo->>Repo: scheduleReview computes the next due time
    Repo->>DB: Save schedule, insert history, read totals
    DB-->>Repo: Commit
    Repo-->>VM: New due time and updated totals
    VM-->>Card: notifyListeners and complete action
    Card-->>Student: Show the next card
```

A study deck contains up to ten due words. Scheduled reviews take priority over unseen words. The screen owns the current card and its revealed state. A write failure leaves that card available for retry. The dashboard checks for a local day change and newly due words when the app resumes and once per minute while it runs.

Quiz generation uses the current library. The quiz view model locks each answer as soon as the user selects it. Finishing a quiz saves the aggregate score before showing the results route. That route replaces the quiz route so the user returns to the dashboard. An abandoned quiz contributes no session to statistics.

Word changes are saved and read back as part of the same transaction. Screen loading and retry states address database opening errors. Action errors are surfaced with a SnackBar. Profile and appearance are read during startup so the selected theme is applied as soon as the main app renders.

Flutter's Provider tutorial covers the `read`, `watch`, and `select` roles used here. [Simple app state management](https://docs.flutter.dev/data-and-backend/state-mgmt/simple)
