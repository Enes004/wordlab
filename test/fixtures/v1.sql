CREATE TABLE categories (
      id INTEGER PRIMARY KEY,
      name TEXT NOT NULL UNIQUE
    );
INSERT INTO categories VALUES (1, 'General English'), (2, 'Academic English'), (3, 'Technical English');
CREATE TABLE words (
      id INTEGER PRIMARY KEY,
      seed_key TEXT UNIQUE,
      category_id INTEGER NOT NULL REFERENCES categories(id),
      english TEXT NOT NULL CHECK(length(trim(english)) > 0),
      turkish TEXT NOT NULL CHECK(length(trim(turkish)) > 0),
      example TEXT NOT NULL CHECK(length(trim(example)) > 0),
      level TEXT NOT NULL CHECK(level IN ('beginner', 'intermediate', 'advanced')),
      favorite INTEGER NOT NULL DEFAULT 0 CHECK(favorite IN (0, 1))
    );
CREATE TABLE word_progress (
      word_id INTEGER PRIMARY KEY REFERENCES words(id) ON DELETE CASCADE,
      interval_days INTEGER NOT NULL CHECK(interval_days >= 0),
      due_at INTEGER NOT NULL
    );
CREATE TABLE review_history (
      id INTEGER PRIMARY KEY,
      word_id INTEGER REFERENCES words(id) ON DELETE SET NULL,
      reviewed_at INTEGER NOT NULL,
      rating TEXT NOT NULL CHECK(rating IN ('again', 'hard', 'easy'))
    );
CREATE INDEX reviews_by_time ON review_history(reviewed_at);
CREATE INDEX reviews_by_word ON review_history(word_id);
CREATE TABLE quiz_sessions (
      id INTEGER PRIMARY KEY,
      completed_at INTEGER NOT NULL,
      total INTEGER NOT NULL CHECK(total > 0),
      correct INTEGER NOT NULL CHECK(correct BETWEEN 0 AND total)
    );
CREATE TABLE profile (
      id INTEGER PRIMARY KEY CHECK(id = 1),
      name TEXT NOT NULL DEFAULT '',
      daily_goal INTEGER NOT NULL DEFAULT 10 CHECK(daily_goal BETWEEN 1 AND 100),
      appearance TEXT NOT NULL DEFAULT 'system'
        CHECK(appearance IN ('system', 'light', 'dark'))
    );
INSERT INTO profile(id) VALUES (1);
