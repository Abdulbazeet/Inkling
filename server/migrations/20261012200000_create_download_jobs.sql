-- +goose Up
CREATE TABLE download_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_book_id UUID NOT NULL REFERENCES user_books(id) ON DELETE CASCADE,
    source_url TEXT NOT NULL,
    format TEXT,
    status TEXT NOT NULL DEFAULT 'queued',
    file_path TEXT,
    error_message TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX download_jobs_user_id_idx ON download_jobs(user_id, created_at DESC);

-- +goose Down
DROP TABLE IF EXISTS download_jobs;