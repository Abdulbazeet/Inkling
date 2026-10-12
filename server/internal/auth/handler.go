package auth

import (
	"encoding/json"
	"net/http"
	"time"
)

type Handler struct {
	service           *Service
	tokenManager      *TokenManager
	refreshTokenStore *RefreshTokenStore
	googleVerifier    *GoogleTokenVerifier
}

func NewHandler(
	service *Service,
	tokenManager *TokenManager,
	refreshTokenStore *RefreshTokenStore,
	googleVerifier *GoogleTokenVerifier,
) *Handler {
	return &Handler{
		service:           service,
		tokenManager:      tokenManager,
		refreshTokenStore: refreshTokenStore,
		googleVerifier:    googleVerifier,
	}
}

type registerRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type loginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type refreshRequest struct {
	RefreshToken string `json:"refresh_token"`
}

type googleRequest struct {
	IDToken string `json:"id_token"`
}

type registerResponse struct {
	ID        string `json:"id"`
	Email     string `json:"email"`
	CreatedAt string `json:"created_at"`
}

type loginResponse struct {
	AccessToken  string       `json:"access_token"`
	RefreshToken string       `json:"refresh_token"`
	User         userResponse `json:"user"`
}

type userResponse struct {
	ID        string `json:"id"`
	Email     string `json:"email"`
	CreatedAt string `json:"created_at"`
}

func (handler *Handler) Register(writer http.ResponseWriter, request *http.Request) {
	var input registerRequest

	if err := json.NewDecoder(request.Body).Decode(&input); err != nil {
		http.Error(writer, "invalid request body", http.StatusBadRequest)
		return
	}

	user, err := handler.service.Register(
		request.Context(),
		input.Email,
		input.Password,
	)
	if err != nil {
		http.Error(writer, err.Error(), http.StatusBadRequest)
		return
	}

	response := registerResponse{
		ID:        user.ID,
		Email:     user.Email,
		CreatedAt: user.CreatedAt.Format("2006-01-02T15:04:05Z07:00"),
	}

	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(http.StatusCreated)
	_ = json.NewEncoder(writer).Encode(response)
}

func (handler *Handler) Login(writer http.ResponseWriter, request *http.Request) {
	var input loginRequest

	if err := json.NewDecoder(request.Body).Decode(&input); err != nil {
		http.Error(writer, "invalid request body", http.StatusBadRequest)
		return
	}

	user, err := handler.service.Login(
		request.Context(),
		input.Email,
		input.Password,
	)
	if err != nil {
		http.Error(writer, err.Error(), http.StatusUnauthorized)
		return
	}

	accessToken, err := handler.tokenManager.CreateAccessToken(user.ID)
	if err != nil {
		http.Error(writer, "could not create access token", http.StatusInternalServerError)
		return
	}
	refreshToken, err := GenerateRefreshToken()
	if err != nil {
		http.Error(writer, "could not create refresh token", http.StatusInternalServerError)
		return
	}
	if err := handler.refreshTokenStore.Create(request.Context(), user.ID, refreshToken); err != nil {
		http.Error(writer, "could not save refresh token", http.StatusInternalServerError)
		return
	}

	response := loginResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		User: userResponse{
			ID:        user.ID,
			Email:     user.Email,
			CreatedAt: user.CreatedAt.Format(time.RFC3339),
		},
	}

	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(http.StatusOK)
	_ = json.NewEncoder(writer).Encode(response)
}

func (handler *Handler) Google(writer http.ResponseWriter, request *http.Request) {
	if handler.googleVerifier == nil {
		http.Error(writer, "Google authentication is not configured", http.StatusServiceUnavailable)
		return
	}

	var input googleRequest
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil || input.IDToken == "" {
		http.Error(writer, "id_token is required", http.StatusBadRequest)
		return
	}

	googleID, email, err := handler.googleVerifier.Verify(request.Context(), input.IDToken)
	if err != nil {
		http.Error(writer, "invalid Google ID token", http.StatusUnauthorized)
		return
	}

	user, err := handler.service.GoogleLogin(request.Context(), googleID, email)
	if err != nil {
		http.Error(writer, "could not sign in with Google", http.StatusInternalServerError)
		return
	}

	accessToken, err := handler.tokenManager.CreateAccessToken(user.ID)
	if err != nil {
		http.Error(writer, "could not create access token", http.StatusInternalServerError)
		return
	}
	refreshToken, err := GenerateRefreshToken()
	if err != nil {
		http.Error(writer, "could not create refresh token", http.StatusInternalServerError)
		return
	}
	if err := handler.refreshTokenStore.Create(request.Context(), user.ID, refreshToken); err != nil {
		http.Error(writer, "could not save refresh token", http.StatusInternalServerError)
		return
	}

	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(http.StatusOK)
	_ = json.NewEncoder(writer).Encode(loginResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		User: userResponse{
			ID:        user.ID,
			Email:     user.Email,
			CreatedAt: user.CreatedAt.Format(time.RFC3339),
		},
	})
}

func (handler *Handler) Refresh(writer http.ResponseWriter, request *http.Request) {
	var input refreshRequest
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil || input.RefreshToken == "" {
		http.Error(writer, "invalid refresh token", http.StatusBadRequest)
		return
	}

	newRefreshToken, err := GenerateRefreshToken()
	if err != nil {
		http.Error(writer, "could not create refresh token", http.StatusInternalServerError)
		return
	}

	userID, err := handler.refreshTokenStore.Rotate(
		request.Context(),
		input.RefreshToken,
		newRefreshToken,
	)
	if err != nil {
		http.Error(writer, "invalid refresh token", http.StatusUnauthorized)
		return
	}

	accessToken, err := handler.tokenManager.CreateAccessToken(userID)
	if err != nil {
		http.Error(writer, "could not create access token", http.StatusInternalServerError)
		return
	}

	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(loginResponse{
		AccessToken:  accessToken,
		RefreshToken: newRefreshToken,
	})
}

func (handler *Handler) Logout(writer http.ResponseWriter, request *http.Request) {
	var input refreshRequest
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil || input.RefreshToken == "" {
		http.Error(writer, "invalid refresh token", http.StatusBadRequest)
		return
	}

	if err := handler.refreshTokenStore.Revoke(request.Context(), input.RefreshToken); err != nil {
		http.Error(writer, "could not revoke refresh token", http.StatusInternalServerError)
		return
	}

	writer.WriteHeader(http.StatusNoContent)
}
