-- +goose Up
CREATE TABLE reading_progress (
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_book_id UUID NOT NULL REFERENCES user_books(id) ON DELETE CASCADE,
    position TEXT NOT NULL,
    percent REAL NOT NULL CHECK (percent >= 0 AND percent <= 1),
    device_id TEXT,
    updated_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (user_id, user_book_id)
);

-- +goose Down
DROP TABLE IF EXISTS reading_progress;