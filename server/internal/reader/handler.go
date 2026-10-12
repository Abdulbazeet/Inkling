package reader

import (
	"encoding/json"
	"net/http"
	"time"

	"book/server/internal/auth"

	"github.com/go-chi/chi/v5"
)

type Handler struct{ repository *Repository }

func NewHandler(repository *Repository) *Handler { return &Handler{repository: repository} }

func (handler *Handler) PutProgress(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}

	var progress Progress
	if err := json.NewDecoder(request.Body).Decode(&progress); err != nil {
		http.Error(writer, "invalid progress body", http.StatusBadRequest)
		return
	}
	progress.UserBookID = chi.URLParam(request, "userBookID")
	if progress.Position == "" || progress.Percent < 0 || progress.Percent > 1 || progress.UpdatedAt.IsZero() {
		http.Error(writer, "position, percent, and updated_at are required", http.StatusBadRequest)
		return
	}
	if progress.UpdatedAt.After(time.Now().Add(5 * time.Minute)) {
		http.Error(writer, "updated_at cannot be in the future", http.StatusBadRequest)
		return
	}

	result, err := handler.repository.UpsertProgress(request.Context(), userID, progress)
	if err != nil {
		http.Error(writer, "library book not found", http.StatusNotFound)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(result)
}

func (handler *Handler) GetProgress(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	progress, err := handler.repository.GetProgress(request.Context(), userID, chi.URLParam(request, "userBookID"))
	if err != nil {
		http.Error(writer, "progress not found", http.StatusNotFound)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(progress)
}
