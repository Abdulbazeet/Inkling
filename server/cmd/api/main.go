package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"book/server/internal/auth"
	"book/server/internal/users"

	"github.com/go-chi/chi/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/joho/godotenv"
)

func main() {
	_ = godotenv.Load()

	databaseURL := os.Getenv("DATABASE_URL")
	port := os.Getenv("PORT")

	if databaseURL == "" {
		log.Fatal("DATABASE_URL is not set")
	}

	if port == "" {
		port = "8080"
	}

	tokenManager, err := auth.NewTokenManager(os.Getenv("JWT_SECRET"))
	if err != nil {
		log.Fatal(err)
	}

	db, err := pgxpool.New(context.Background(), databaseURL)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()

	if err := db.Ping(context.Background()); err != nil {
		log.Fatal(err)
	}
	userRepository := users.NewRepository(db)
	authService := auth.NewService(userRepository)
	refreshTokenStore := auth.NewRefreshTokenStore(db)
	authHandler := auth.NewHandler(authService, tokenManager, refreshTokenStore)

	router := chi.NewRouter()

	router.Get("/health", func(writer http.ResponseWriter, request *http.Request) {
		writer.WriteHeader(http.StatusOK)
		_, _ = writer.Write([]byte(`{"status":"ok","database":"connected"}`))
	})
	router.Post("/api/v1/auth/register", authHandler.Register)
	router.Post("/api/v1/auth/login", authHandler.Login)
	router.Post("/api/v1/auth/refresh", authHandler.Refresh)
	router.Post("/api/v1/auth/logout", authHandler.Logout)

	log.Printf("API running on http://localhost:%s", port)
	log.Fatal(http.ListenAndServe(":"+port, router))
}
