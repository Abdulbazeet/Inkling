package users

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

type User struct {
	ID           string     `json:"id"`
	Email        string     `json:"email"`
	PasswordHash string     `json:"-"`
	CreatedAt    time.Time  `json:"created_at"`
	DeletedAt    *time.Time `json:"deleted_at"`
}

type Repository struct {
	db *pgxpool.Pool
}

func NewRepository(db *pgxpool.Pool) *Repository {
	return &Repository{db: db}
}

func (repository *Repository) Create(
	ctx context.Context,
	email string,
	passwordHash string,
) (User, error) {
	var user User

	err := repository.db.QueryRow(
		ctx,
		`
        INSERT INTO users (email, password_hash)
        VALUES ($1, $2)
        RETURNING id, email, created_at, deleted_at
        `,
		email,
		passwordHash,
	).Scan(
		&user.ID,
		&user.Email,
		&user.CreatedAt,
		&user.DeletedAt,
	)

	return user, err
}

func (repository *Repository) FindByEmail(
	ctx context.Context,
	email string,
) (User, error) {
	var user User

	err := repository.db.QueryRow(
		ctx,
		`
		SELECT id, email, password_hash, created_at, deleted_at
		FROM users
		WHERE email = $1 AND deleted_at IS NULL
		`,
		email,
	).Scan(
		&user.ID,
		&user.Email,
		&user.PasswordHash,
		&user.CreatedAt,
		&user.DeletedAt,
	)

	return user, err
}

func (repository *Repository) FindByGoogleID(
	ctx context.Context,
	googleID string,
) (User, error) {
	var user User

	err := repository.db.QueryRow(
		ctx,
		`
		SELECT id, email, password_hash, created_at, deleted_at
		FROM users
		WHERE google_id = $1 AND deleted_at IS NULL
		`,
		googleID,
	).Scan(
		&user.ID,
		&user.Email,
		&user.PasswordHash,
		&user.CreatedAt,
		&user.DeletedAt,
	)

	return user, err
}

func (repository *Repository) CreateGoogleUser(
	ctx context.Context,
	email string,
	googleID string,
) (User, error) {
	var user User

	err := repository.db.QueryRow(
		ctx,
		`
		INSERT INTO users (email, google_id)
		VALUES ($1, $2)
		RETURNING id, email, password_hash, created_at, deleted_at
		`,
		email,
		googleID,
	).Scan(
		&user.ID,
		&user.Email,
		&user.PasswordHash,
		&user.CreatedAt,
		&user.DeletedAt,
	)

	return user, err
}

func (repository *Repository) LinkGoogleID(
	ctx context.Context,
	userID string,
	googleID string,
) (User, error) {
	var user User

	err := repository.db.QueryRow(
		ctx,
		`
		UPDATE users
		SET google_id = $2
		WHERE id = $1 AND deleted_at IS NULL
		RETURNING id, email, password_hash, created_at, deleted_at
		`,
		userID,
		googleID,
	).Scan(
		&user.ID,
		&user.Email,
		&user.PasswordHash,
		&user.CreatedAt,
		&user.DeletedAt,
	)

	return user, err
}

func IsNotFound(err error) bool {
	return err == pgx.ErrNoRows
}
