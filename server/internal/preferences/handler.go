package preferences

import (
	"encoding/json"
	"net/http"

	"book/server/internal/auth"
)

type Handler struct {
	repository *Repository
}

func NewHandler(repository *Repository) *Handler {
	return &Handler{repository: repository}
}

func (handler *Handler) Get(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}

	preference, err := handler.repository.Get(request.Context(), userID)
	if err != nil {
		if IsNotFound(err) {
			http.Error(writer, "preferences not found", http.StatusNotFound)
			return
		}
		http.Error(writer, "could not load preferences", http.StatusInternalServerError)
		return
	}

	writeJSON(writer, http.StatusOK, preference)
}

func (handler *Handler) Post(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}

	var input Request
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil {
		http.Error(writer, "invalid preferences body", http.StatusBadRequest)
		return
	}

	preference, err := handler.repository.CreateOrReplace(request.Context(), userID, input)
	if err != nil {
		http.Error(writer, "could not save preferences", http.StatusBadRequest)
		return
	}

	writeJSON(writer, http.StatusCreated, preference)
}

func (handler *Handler) Put(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}

	var input Request
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil {
		http.Error(writer, "invalid preferences body", http.StatusBadRequest)
		return
	}

	preference, err := handler.repository.Update(request.Context(), userID, input)
	if err != nil {
		if IsNotFound(err) {
			http.Error(writer, "preferences not found", http.StatusNotFound)
			return
		}
		http.Error(writer, "could not update preferences", http.StatusBadRequest)
		return
	}

	writeJSON(writer, http.StatusOK, preference)
}

func writeJSON(writer http.ResponseWriter, status int, value any) {
	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(status)
	_ = json.NewEncoder(writer).Encode(value)
}
