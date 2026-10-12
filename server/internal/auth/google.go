package auth

import (
	"context"
	"errors"
	"strings"

	"book/server/internal/users"

	"google.golang.org/api/idtoken"
)

type GoogleTokenVerifier struct {
	clientID string
}

func NewGoogleTokenVerifier(clientID string) (*GoogleTokenVerifier, error) {
	if strings.TrimSpace(clientID) == "" {
		return nil, errors.New("GOOGLE_CLIENT_ID is required")
	}

	return &GoogleTokenVerifier{clientID: clientID}, nil
}

func (verifier *GoogleTokenVerifier) Verify(
	ctx context.Context,
	token string,
) (string, string, error) {
	payload, err := idtoken.Validate(ctx, token, verifier.clientID)
	if err != nil {
		return "", "", errors.New("invalid Google ID token")
	}

	email, emailOK := payload.Claims["email"].(string)
	emailVerified, emailVerifiedOK := payload.Claims["email_verified"].(bool)
	if payload.Subject == "" || !emailOK || !emailVerifiedOK || !emailVerified {
		return "", "", errors.New("Google account email is not verified")
	}

	return payload.Subject, strings.ToLower(strings.TrimSpace(email)), nil
}

func (service *Service) GoogleLogin(
	ctx context.Context,
	googleID string,
	email string,
) (users.User, error) {
	user, err := service.userRepository.FindByGoogleID(ctx, googleID)
	if err == nil {
		return user, nil
	}
	if !users.IsNotFound(err) {
		return users.User{}, err
	}

	user, err = service.userRepository.FindByEmail(ctx, email)
	if err == nil {
		return service.userRepository.LinkGoogleID(ctx, user.ID, googleID)
	}
	if !users.IsNotFound(err) {
		return users.User{}, err
	}

	return service.userRepository.CreateGoogleUser(ctx, email, googleID)
}
