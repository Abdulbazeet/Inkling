package auth

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

const refreshTokenLifetime = 30 * 24 * time.Hour

type RefreshTokenStore struct {
	db *pgxpool.Pool
}

func NewRefreshTokenStore(db *pgxpool.Pool) *RefreshTokenStore {
	return &RefreshTokenStore{db: db}
}

func (store *RefreshTokenStore) Create(
	ctx context.Context,
	userID string,
	token string,
) error {
	_, err := store.db.Exec(
		ctx,
		`
		INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
		VALUES ($1, $2, $3)
		`,
		userID,
		HashRefreshToken(token),
		time.Now().Add(refreshTokenLifetime),
	)
	return err
}

func (store *RefreshTokenStore) Rotate(
	ctx context.Context,
	oldToken string,
	newToken string,
) (string, error) {
	tx, err := store.db.Begin(ctx)
	if err != nil {
		return "", err
	}
	defer tx.Rollback(ctx)

	var userID string
	err = tx.QueryRow(
		ctx,
		`
		SELECT user_id
		FROM refresh_tokens
		WHERE token_hash = $1
		  AND revoked_at IS NULL
		  AND expires_at > NOW()
		FOR UPDATE
		`,
		HashRefreshToken(oldToken),
	).Scan(&userID)
	if err != nil {
		return "", errors.New("invalid refresh token")
	}

	_, err = tx.Exec(
		ctx,
		`UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = $1`,
		HashRefreshToken(oldToken),
	)
	if err != nil {
		return "", err
	}

	_, err = tx.Exec(
		ctx,
		`
		INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
		VALUES ($1, $2, $3)
		`,
		userID,
		HashRefreshToken(newToken),
		time.Now().Add(refreshTokenLifetime),
	)
	if err != nil {
		return "", err
	}

	if err := tx.Commit(ctx); err != nil {
		return "", err
	}

	return userID, nil
}

func (store *RefreshTokenStore) Revoke(
	ctx context.Context,
	token string,
) error {
	_, err := store.db.Exec(
		ctx,
		`UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = $1 AND revoked_at IS NULL`,
		HashRefreshToken(token),
	)
	return err
}
