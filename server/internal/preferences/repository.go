package preferences

import (
	"context"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Repository struct {
	db *pgxpool.Pool
}

func NewRepository(db *pgxpool.Pool) *Repository {
	return &Repository{db: db}
}

func (repository *Repository) Get(
	ctx context.Context,
	userID string,
) (Preference, error) {
	var preference Preference

	err := repository.db.QueryRow(ctx, `
		SELECT
			user_id,
			daily_goal,
			daily_reminder,
			reminder_time,
			is_premium,
			premium_type,
			created_at,
			updated_at,
			genre
		FROM user_preferences
		WHERE user_id = $1
	`, userID).Scan(
		&preference.UserID,
		&preference.DailyGoal,
		&preference.DailyReminder,
		&preference.ReminderTime,
		&preference.IsPremium,
		&preference.PremiumType,
		&preference.CreatedAt,
		&preference.UpdatedAt,
		&preference.Genre,
	)

	return preference, err
}

func (repository *Repository) CreateOrReplace(
	ctx context.Context,
	userID string,
	request Request,
) (Preference, error) {
	dailyGoal := valueOrDefault(request.DailyGoal, "10")
	dailyReminder := valueOrDefault(request.DailyReminder, false)
	isPremium := valueOrDefault(request.IsPremium, false)

	_, err := repository.db.Exec(ctx, `
		INSERT INTO user_preferences (
			user_id,
			daily_goal,
			daily_reminder,
			reminder_time,
			is_premium,
			premium_type,
			genre
		)
		VALUES (
			$1, $2, $3, $4, $5,
			NULLIF(BTRIM($6), ''),
			$7
		)
		ON CONFLICT (user_id) DO UPDATE SET
			daily_goal = EXCLUDED.daily_goal,
			daily_reminder = EXCLUDED.daily_reminder,
			reminder_time = EXCLUDED.reminder_time,
			is_premium = EXCLUDED.is_premium,
			premium_type = EXCLUDED.premium_type,
			genre = EXCLUDED.genre,
			updated_at = NOW()
	`,
		userID,
		dailyGoal,
		dailyReminder,
		request.ReminderTime,
		isPremium,
		valueOrDefault(request.PremiumType, ""),
		request.Genre,
	)

	if err != nil {
		return Preference{}, err
	}

	return repository.Get(ctx, userID)
}

func (repository *Repository) Update(
	ctx context.Context,
	userID string,
	request Request,
) (Preference, error) {
	_, err := repository.db.Exec(ctx, `
		UPDATE user_preferences
		SET
			daily_goal = COALESCE($2, daily_goal),
			daily_reminder = COALESCE($3, daily_reminder),
			reminder_time = CASE
				WHEN $3 IS NOT NULL AND $3 = false THEN NULL
				WHEN $4::boolean THEN $5::timestamptz
				ELSE reminder_time
			END,
			is_premium = COALESCE($6, is_premium),
			premium_type = CASE
				WHEN $6 IS NOT NULL AND $6 = false THEN NULL
				WHEN $7::boolean THEN NULLIF(BTRIM($8), '')
				ELSE premium_type
			END,
			genre = COALESCE($9::text[], genre),
			updated_at = NOW()
		WHERE user_id = $1
	`,
		userID,
		request.DailyGoal,
		request.DailyReminder,
		request.ReminderTime != nil,
		request.ReminderTime,
		request.IsPremium,
		request.PremiumType != nil,
		valueOrDefault(request.PremiumType, ""),
		request.Genre,
	)

	if err != nil {
		return Preference{}, err
	}

	return repository.Get(ctx, userID)
}

func valueOrDefault[T any](value *T, fallback T) T {
	if value == nil {
		return fallback
	}

	return *value
}

func IsNotFound(err error) bool {
	return err == pgx.ErrNoRows
}
