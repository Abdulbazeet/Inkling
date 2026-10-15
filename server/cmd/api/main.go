package main

import (
	"context"
	"log"
	"net/http"
	"os"

	"book/server/internal/auth"
	"book/server/internal/catalog"
	"book/server/internal/library"
	"book/server/internal/preferences"
	"book/server/internal/reader"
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
	var googleVerifier *auth.GoogleTokenVerifier
	googleClientID := os.Getenv("GOOGLE_CLIENT_ID")
	if googleClientID != "" {
		googleVerifier, err = auth.NewGoogleTokenVerifier(googleClientID)
		if err != nil {
			log.Fatal(err)
		}
	}
	authHandler := auth.NewHandler(authService, tokenManager, refreshTokenStore, googleVerifier)
	catalogService := catalog.NewSearchService(catalog.NewHTTPProvider())
	catalogHandler := catalog.NewHandler(catalogService)
	libraryHandler := library.NewHandler(library.NewRepository(db))
	readerHandler := reader.NewHandler(reader.NewRepository(db))
	preferencesHandler := preferences.NewHandler(preferences.NewRepository(db))

	router := chi.NewRouter()

	router.Get("/health", func(writer http.ResponseWriter, request *http.Request) {
		writer.WriteHeader(http.StatusOK)
		_, _ = writer.Write([]byte(`{"status":"ok","database":"connected"}`))
	})
	router.Post("/api/v1/auth/register", authHandler.Register)
	router.Post("/api/v1/auth/login", authHandler.Login)
	router.Post("/api/v1/auth/google", authHandler.Google)
	router.Post("/api/v1/auth/refresh", authHandler.Refresh)
	router.Post("/api/v1/auth/logout", authHandler.Logout)
	router.Get("/api/v1/search", catalogHandler.Search)
	router.Get("/api/v1/books/sources", libraryHandler.Sources)
	router.Group(func(router chi.Router) {
		router.Use(tokenManager.RequireAuth)
		router.Post("/api/v1/library", libraryHandler.Add)
		router.Get("/api/v1/library", libraryHandler.List)
		router.Delete("/api/v1/library/{userBookID}", libraryHandler.Delete)
		router.Post("/api/v1/library/downloads", libraryHandler.StartDownload)
		router.Get("/api/v1/library/downloads/{jobID}", libraryHandler.DownloadStatus)
		router.Get("/api/v1/library/downloads/{jobID}/file", libraryHandler.DownloadFile)
		router.Put("/api/v1/library/{userBookID}/progress", readerHandler.PutProgress)
		router.Get("/api/v1/library/{userBookID}/progress", readerHandler.GetProgress)
		router.Get("/api/v1/preferences", preferencesHandler.Get)
		router.Post("/api/v1/preferences", preferencesHandler.Post)
		router.Put("/api/v1/preferences", preferencesHandler.Put)
	})

	log.Printf("API running on http://localhost:%s", port)
	log.Fatal(http.ListenAndServe(":"+port, router))
}
