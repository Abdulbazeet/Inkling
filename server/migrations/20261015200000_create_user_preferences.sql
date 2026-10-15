-- +goose Up
CREATE TABLE user_preferences (
    user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    daily_goal TEXT NOT NULL DEFAULT '10',
    daily_reminder BOOLEAN NOT NULL DEFAULT false,
    reminder_time TIMESTAMPTZ,
    is_premium BOOLEAN NOT NULL DEFAULT false,
    premium_type TEXT,
    genre TEXT[] NOT NULL DEFAULT '{}',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT premium_type_required CHECK (
        is_premium = false OR NULLIF(BTRIM(premium_type), '') IS NOT NULL
    ),
    CONSTRAINT reminder_time_required CHECK (
        daily_reminder = false OR reminder_time IS NOT NULL
    )
);

-- +goose Down
DROP TABLE IF EXISTS user_preferences;