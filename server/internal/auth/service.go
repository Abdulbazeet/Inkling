package auth

import (
	"context"
	"errors"
	"strings"

	"book/server/internal/users"
)

type Service struct {
	userRepository *users.Repository
}

func NewService(userRepository *users.Repository) *Service {
	return &Service{
		userRepository: userRepository,
	}
}

func (service *Service) Register(
	ctx context.Context,
	email string,
	password string,
) (users.User, error) {
	email = strings.TrimSpace(strings.ToLower(email))

	if email == "" {
		return users.User{}, errors.New("email is required")
	}

	if len(password) < 8 {
		return users.User{}, errors.New("password must be at least 8 characters")
	}

	passwordHash, err := HashPassword(password)
	if err != nil {
		return users.User{}, err
	}

	return service.userRepository.Create(ctx, email, passwordHash)
}

func (service *Service) Login(
	ctx context.Context,
	email string,
	password string,
) (users.User, error) {
	email = strings.TrimSpace(strings.ToLower(email))

	if email == "" || password == "" {
		return users.User{}, errors.New("invalid email or password")
	}

	user, err := service.userRepository.FindByEmail(ctx, email)
	if err != nil || CheckPassword(password, user.PasswordHash) != nil {
		return users.User{}, errors.New("invalid email or password")
	}

	return user, nil
}
