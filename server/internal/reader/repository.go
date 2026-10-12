package reader

import (
	"context"

	"github.com/jackc/pgx/v5/pgxpool"
)

type Repository struct{ db *pgxpool.Pool }

func NewRepository(db *pgxpool.Pool) *Repository { return &Repository{db: db} }

func (repository *Repository) UpsertProgress(ctx context.Context, userID string, progress Progress) (Progress, error) {
	var result Progress
	err := repository.db.QueryRow(ctx, `
		INSERT INTO reading_progress (user_id, user_book_id, position, percent, device_id, updated_at)
		SELECT $1, id, $3, $4, NULLIF($5, ''), $6
		FROM user_books
		WHERE id = $2 AND user_id = $1 AND deleted_at IS NULL
		ON CONFLICT (user_id, user_book_id) DO UPDATE
		SET position = EXCLUDED.position,
		    percent = EXCLUDED.percent,
		    device_id = EXCLUDED.device_id,
		    updated_at = EXCLUDED.updated_at
		WHERE EXCLUDED.updated_at >= reading_progress.updated_at
		RETURNING user_book_id, position, percent, COALESCE(device_id, ''), updated_at
	`, userID, progress.UserBookID, progress.Position, progress.Percent, progress.DeviceID, progress.UpdatedAt).Scan(
		&result.UserBookID, &result.Position, &result.Percent, &result.DeviceID, &result.UpdatedAt,
	)
	if err != nil {
		return repository.GetProgress(ctx, userID, progress.UserBookID)
	}
	return result, err
}

func (repository *Repository) GetProgress(ctx context.Context, userID, userBookID string) (Progress, error) {
	var progress Progress
	err := repository.db.QueryRow(ctx, `
		SELECT user_book_id, position, percent, COALESCE(device_id, ''), updated_at
		FROM reading_progress
		WHERE user_id = $1 AND user_book_id = $2
	`, userID, userBookID).Scan(
		&progress.UserBookID, &progress.Position, &progress.Percent, &progress.DeviceID, &progress.UpdatedAt,
	)
	return progress, err
}
