package auth

import (
	"context"
	"net/http"
	"strings"
)

type contextKey string

const userIDKey contextKey = "user_id"

func (manager *TokenManager) RequireAuth(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		value := request.Header.Get("Authorization")
		if !strings.HasPrefix(value, "Bearer ") {
			http.Error(writer, "authorization required", http.StatusUnauthorized)
			return
		}

		userID, err := manager.ParseAccessToken(strings.TrimSpace(strings.TrimPrefix(value, "Bearer ")))
		if err != nil {
			http.Error(writer, "invalid access token", http.StatusUnauthorized)
			return
		}

		ctx := context.WithValue(request.Context(), userIDKey, userID)
		next.ServeHTTP(writer, request.WithContext(ctx))
	})
}

func UserIDFromContext(ctx context.Context) (string, bool) {
	userID, ok := ctx.Value(userIDKey).(string)
	return userID, ok && userID != ""
}
