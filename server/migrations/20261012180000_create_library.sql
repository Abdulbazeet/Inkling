-- +goose Up
CREATE TABLE books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    external_id TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    authors TEXT[] NOT NULL DEFAULT '{}',
    description TEXT,
    first_year INT,
    language TEXT,
    cover_url TEXT,
    isbn_10 TEXT,
    isbn_13 TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE user_books (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    book_id UUID NOT NULL REFERENCES books(id) ON DELETE CASCADE,
    origin TEXT NOT NULL DEFAULT 'catalog',
    status TEXT NOT NULL DEFAULT 'pending',
    added_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    UNIQUE (user_id, book_id)
);

CREATE INDEX user_books_user_id_idx ON user_books(user_id);

-- +goose Down
DROP TABLE IF EXISTS user_books;
DROP TABLE IF EXISTS books;