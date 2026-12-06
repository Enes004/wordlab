# SQLite database

`AppDatabase` opens `lexistep.db` in the Android app's private database directory with schema version 1. Unit and widget tests supply the same schema with a separate SQLite FFI factory.

```mermaid
erDiagram
    CATEGORIES ||--o{ WORDS : classifies
    WORDS ||--o| WORD_PROGRESS : schedules
    WORDS o|--o{ REVIEW_HISTORY : records
    CATEGORIES {
        INTEGER id PK
        TEXT name UK
    }
    WORDS {
        INTEGER id PK
        TEXT seed_key UK
        INTEGER category_id FK
        TEXT english
        TEXT turkish
        TEXT example
        TEXT level
        INTEGER favorite
    }
    WORD_PROGRESS {
        INTEGER word_id PK,FK
        INTEGER interval_days
        INTEGER due_at
    }
    REVIEW_HISTORY {
        INTEGER id PK
        INTEGER word_id FK
        INTEGER reviewed_at
        TEXT rating
    }
    QUIZ_SESSIONS {
        INTEGER id PK
        INTEGER completed_at
        INTEGER total
        INTEGER correct
    }
    PROFILE {
        INTEGER id PK
        TEXT name
        INTEGER daily_goal
        TEXT appearance
    }
```

| Table | Constraints and meaning |
| --- | --- |
| `categories` | Three unique category names. Each word belongs to an existing category. |
| `words` | Nonblank English, Turkish and example text. Level is beginner, intermediate or advanced. Favorite is 0 or 1. Bundled rows have a unique seed identifier. User-created rows have a null seed identifier. |
| `word_progress` | At most one schedule per word. A nonnegative interval and due timestamp describe its next review. Deleting the word cascades to its schedule. |
| `review_history` | One row per submitted rating. Deleting a word clears the event's foreign key and preserves the recorded activity. Indexes support timestamp filtering and word deletion. |
| `quiz_sessions` | One row per completed quiz. Total is positive and correct answers range from zero through total. The app stores totals for statistics. Per-question feedback lives in memory on the results route. |
| `profile` | A single row with ID 1. The goal is 1–100 reviews. Appearance is system, light or dark. The default goal is 10 and the display name starts empty. |

## Initialization and future changes

`onConfigure` enables `PRAGMA foreign_keys = ON`. SQLite creation runs in a transaction. `onCreate` creates the tables, inserts categories and the profile, and batches the 322 TSV entries. An invalid row fails the transaction so a retry can start from a consistent database. On later opens of the same file and schema version, `onCreate` is skipped. The stable, unique `seed_key` guards against duplicate bundled entries. Edits and deletions survive reopening.

If the schema changes, increase the version and implement an explicit `onUpgrade`. A future seed import must account for prior user modifications and deletions.

## Representative queries

The full schema is in `lib/database/app_database.dart` and queries are in `lib/repositories/learning_repository.dart`. SQLite timestamps are integer milliseconds since the Unix epoch.

```sql
SELECT words.*, word_progress.due_at
FROM words
LEFT JOIN word_progress ON words.id = word_progress.word_id
ORDER BY english COLLATE NOCASE, words.id;

UPDATE words SET favorite = ? WHERE id = ?;
DELETE FROM words WHERE id = ?;

SELECT COUNT(*) FROM review_history
WHERE reviewed_at >= ? AND reviewed_at < ?;

SELECT COALESCE(SUM(total), 0) AS answers,
       COALESCE(SUM(correct), 0) AS correct
FROM quiz_sessions;
```

The parameterized CRUD calls use sqflite's `insert`, `update`, and `delete` helpers. Category, level and favorites filters run over the loaded word list in Dart. The daily total uses the half-open interval from local midnight up to the next local midnight. This accounts for calendar days with clock changes. The all-time quiz accuracy divides the sum of correct answers by the sum of submitted quiz questions.

The review transaction reads the previous interval, writes the schedule and adds a history record before calculating totals. The quiz transaction inserts the result and reads updated totals. Both return to the view model after commit.

[SQLite foreign-key behavior](https://sqlite.org/foreignkeys.html) · [sqflite usage and transactions](https://pub.dev/packages/sqflite)
