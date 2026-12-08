ALTER TABLE words ADD COLUMN part_of_speech TEXT NOT NULL DEFAULT '';
ALTER TABLE words ADD COLUMN example_translation TEXT NOT NULL DEFAULT '';
ALTER TABLE words ADD COLUMN cefr TEXT NOT NULL DEFAULT '';
ALTER TABLE words ADD COLUMN synonyms TEXT NOT NULL DEFAULT '';
ALTER TABLE words ADD COLUMN antonyms TEXT NOT NULL DEFAULT '';
ALTER TABLE words ADD COLUMN notes TEXT NOT NULL DEFAULT '';
CREATE TABLE collections (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL COLLATE NOCASE UNIQUE CHECK(length(trim(name)) > 0),
  description TEXT NOT NULL,
  icon INTEGER NOT NULL,
  color INTEGER NOT NULL
);
CREATE TABLE word_collections (
  word_id INTEGER NOT NULL REFERENCES words(id) ON DELETE CASCADE,
  collection_id INTEGER NOT NULL REFERENCES collections(id) ON DELETE CASCADE,
  PRIMARY KEY(word_id, collection_id)
);
CREATE INDEX collection_words ON word_collections(collection_id);
CREATE TABLE practice_history (
  id INTEGER PRIMARY KEY,
  practiced_at INTEGER NOT NULL,
  correct INTEGER NOT NULL CHECK(correct IN (0, 1))
);
CREATE TABLE word_mistakes (
  word_id INTEGER PRIMARY KEY REFERENCES words(id) ON DELETE CASCADE,
  misses INTEGER NOT NULL CHECK(misses > 0)
);
