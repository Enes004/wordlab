CREATE TABLE words (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      turkish TEXT NOT NULL CHECK(length(trim(turkish)) > 0),
      english TEXT NOT NULL CHECK(length(trim(english)) > 0),
      example TEXT NOT NULL DEFAULT ''
    );
CREATE TABLE collections (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL COLLATE NOCASE UNIQUE CHECK(length(trim(name)) > 0)
    );
CREATE TABLE word_collections (
      word_id INTEGER NOT NULL REFERENCES words(id) ON DELETE CASCADE,
      collection_id INTEGER NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
      PRIMARY KEY(word_id, collection_id)
    );
CREATE INDEX collection_memberships ON word_collections(collection_id);
CREATE TABLE word_progress (
      word_id INTEGER PRIMARY KEY REFERENCES words(id) ON DELETE CASCADE,
      interval_days INTEGER NOT NULL CHECK(interval_days >= 0),
      due_at INTEGER NOT NULL
    );
CREATE TABLE activity (
      id INTEGER PRIMARY KEY,
      word_id INTEGER REFERENCES words(id) ON DELETE SET NULL,
      occurred_at INTEGER,
      kind TEXT NOT NULL CHECK(kind IN ('review', 'writing', 'quiz', 'legacy_mistakes')),
      rating TEXT CHECK(rating IN ('again', 'hard', 'easy')),
      total INTEGER NOT NULL CHECK(total > 0),
      correct INTEGER NOT NULL CHECK(correct BETWEEN 0 AND total)
    );
CREATE INDEX activity_by_time ON activity(occurred_at);
CREATE TABLE preferences (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      appearance TEXT NOT NULL DEFAULT 'system' CHECK(appearance IN ('system', 'light', 'dark'))
    );
INSERT INTO preferences(id) VALUES (1);
