package library

import (
	"context"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type Repository struct{ db *pgxpool.Pool }

func NewRepository(db *pgxpool.Pool) *Repository { return &Repository{db: db} }

func (repository *Repository) Add(ctx context.Context, userID string, input BookInput) (UserBook, error) {
	var result UserBook
	err := repository.db.QueryRow(ctx, `
		WITH inserted_book AS (
			INSERT INTO books (external_id, title, authors, description, first_year, language, cover_url, isbn_10, isbn_13)
			VALUES ($1, $2, $3, NULLIF($4, ''), NULLIF($5, 0), NULLIF($6, ''), NULLIF($7, ''), NULLIF($8, ''), NULLIF($9, ''))
			ON CONFLICT (external_id) DO UPDATE SET title = EXCLUDED.title, authors = EXCLUDED.authors
			RETURNING id, external_id, title, authors
		), added AS (
			INSERT INTO user_books (user_id, book_id)
			SELECT $10, id FROM inserted_book
			ON CONFLICT (user_id, book_id) DO UPDATE SET deleted_at = NULL
			RETURNING id, book_id, status, added_at
		)
		SELECT added.id, inserted_book.external_id, inserted_book.title, inserted_book.authors, added.status, added.added_at
		FROM added JOIN inserted_book ON true
	`, input.ExternalID, input.Title, input.Authors, input.Description, input.FirstYear, input.Language, input.CoverURL, input.ISBN10, input.ISBN13, userID).Scan(
		&result.ID, &result.ExternalID, &result.Title, &result.Authors, &result.Status, &result.AddedAt,
	)
	return result, err
}

func (repository *Repository) List(ctx context.Context, userID string) ([]UserBook, error) {
	rows, err := repository.db.Query(ctx, `
		SELECT ub.id, b.external_id, b.title, b.authors, ub.status, ub.added_at
		FROM user_books ub JOIN books b ON b.id = ub.book_id
		WHERE ub.user_id = $1 AND ub.deleted_at IS NULL
		ORDER BY ub.added_at DESC
	`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	books := make([]UserBook, 0)
	for rows.Next() {
		var book UserBook
		if err := rows.Scan(&book.ID, &book.ExternalID, &book.Title, &book.Authors, &book.Status, &book.AddedAt); err != nil {
			return nil, err
		}
		books = append(books, book)
	}
	return books, rows.Err()
}

func (repository *Repository) Delete(ctx context.Context, userID, userBookID string) error {
	result, err := repository.db.Exec(ctx, `
		UPDATE user_books
		SET deleted_at = NOW()
		WHERE id = $1 AND user_id = $2 AND deleted_at IS NULL
	`, userBookID, userID)
	if err != nil {
		return err
	}
	if result.RowsAffected() == 0 {
		return pgx.ErrNoRows
	}
	return nil
}

func (repository *Repository) CreateDownloadJob(ctx context.Context, userID, userBookID, sourceURL, format string) (DownloadJob, error) {
	var job DownloadJob
	err := repository.db.QueryRow(ctx, `
		INSERT INTO download_jobs (user_id, user_book_id, source_url, format)
		SELECT $1, id, $3, NULLIF($4, '') FROM user_books WHERE id = $2 AND user_id = $1 AND deleted_at IS NULL
		RETURNING id, user_book_id, COALESCE(format, ''), status, created_at, updated_at
	`, userID, userBookID, sourceURL, format).Scan(&job.ID, &job.UserBookID, &job.Format, &job.Status, &job.CreatedAt, &job.UpdatedAt)
	return job, err
}

func (repository *Repository) GetDownloadJob(ctx context.Context, userID, jobID string) (DownloadJob, error) {
	var job DownloadJob
	err := repository.db.QueryRow(ctx, `
		SELECT id, user_book_id, COALESCE(format, ''), status, COALESCE(file_path, ''), COALESCE(error_message, ''), created_at, updated_at
		FROM download_jobs WHERE id = $1 AND user_id = $2
	`, jobID, userID).Scan(&job.ID, &job.UserBookID, &job.Format, &job.Status, &job.FilePath, &job.Error, &job.CreatedAt, &job.UpdatedAt)
	return job, err
}

func (repository *Repository) MarkDownload(ctx context.Context, jobID, status, filePath, message string) error {
	tx, err := repository.db.Begin(ctx)
	if err != nil {
		return err
	}
	defer tx.Rollback(ctx)

	var userBookID string
	err = tx.QueryRow(ctx, `
		UPDATE download_jobs
		SET status = $2, file_path = NULLIF($3, ''), error_message = NULLIF($4, ''), updated_at = NOW()
		WHERE id = $1
		RETURNING user_book_id
	`, jobID, status, filePath, message).Scan(&userBookID)
	if err != nil {
		return err
	}

	if _, err := tx.Exec(ctx, `UPDATE user_books SET status = $2 WHERE id = $1`, userBookID, status); err != nil {
		return err
	}

	return tx.Commit(ctx)
}
