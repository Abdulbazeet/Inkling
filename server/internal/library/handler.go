package library

import (
	"context"
	"encoding/json"
	"net/http"
	"strings"

	"book/server/internal/auth"

	"github.com/go-chi/chi/v5"
)

type Handler struct {
	repository *Repository
	resolver   *sourceResolver
}

func NewHandler(repository *Repository) *Handler {
	return &Handler{repository: repository, resolver: newSourceResolver()}
}

type downloadRequest struct {
	UserBookID string `json:"user_book_id"`
	SourceURL  string `json:"source_url"`
	Format     string `json:"format"`
}

func (handler *Handler) StartDownload(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	var input downloadRequest
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil || input.UserBookID == "" || input.SourceURL == "" {
		http.Error(writer, "user_book_id and source_url are required", http.StatusBadRequest)
		return
	}
	if err := validateDownloadURL(input.SourceURL); err != nil {
		http.Error(writer, err.Error(), http.StatusBadRequest)
		return
	}
	job, err := handler.repository.CreateDownloadJob(request.Context(), userID, input.UserBookID, input.SourceURL, input.Format)
	if err != nil {
		http.Error(writer, "library book not found", http.StatusNotFound)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(http.StatusAccepted)
	_ = json.NewEncoder(writer).Encode(job)

	go handler.runDownload(job, userID, input.SourceURL)
}

func (handler *Handler) runDownload(job DownloadJob, userID, sourceURL string) {
	ctx := context.Background()
	if err := handler.repository.MarkDownload(ctx, job.ID, "downloading", "", ""); err != nil {
		return
	}
	format := strings.TrimPrefix(job.Format, ".")
	path, err := createDownloadPath("storage", userID, job.ID, format)
	if err == nil {
		err = downloadFile(ctx, sourceURL, path)
	}
	if err != nil {
		_ = handler.repository.MarkDownload(ctx, job.ID, "failed", "", err.Error())
		return
	}
	_ = handler.repository.MarkDownload(ctx, job.ID, "ready", path, "")
}

func (handler *Handler) DownloadStatus(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	job, err := handler.repository.GetDownloadJob(request.Context(), userID, chi.URLParam(request, "jobID"))
	if err != nil {
		http.Error(writer, "download job not found", http.StatusNotFound)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(job)
}

func (handler *Handler) DownloadFile(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}

	job, err := handler.repository.GetDownloadJob(request.Context(), userID, chi.URLParam(request, "jobID"))
	if err != nil {
		http.Error(writer, "download job not found", http.StatusNotFound)
		return
	}
	if job.Status != "ready" || job.FilePath == "" {
		http.Error(writer, "download is not ready", http.StatusConflict)
		return
	}

	writer.Header().Set("Content-Disposition", "attachment")
	http.ServeFile(writer, request, job.FilePath)
}

func (handler *Handler) Sources(writer http.ResponseWriter, request *http.Request) {
	sources, err := handler.resolver.Resolve(
		request.URL.Query().Get("title"),
		request.URL.Query().Get("external_id"),
	)
	if err != nil {
		http.Error(writer, "could not resolve legal sources", http.StatusBadGateway)
		return
	}

	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(map[string]any{"sources": sources})
}

func (handler *Handler) Add(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	var input BookInput
	if err := json.NewDecoder(request.Body).Decode(&input); err != nil || input.ExternalID == "" || input.Title == "" {
		http.Error(writer, "book id and title are required", http.StatusBadRequest)
		return
	}
	book, err := handler.repository.Add(request.Context(), userID, input)
	if err != nil {
		http.Error(writer, "could not add book", http.StatusInternalServerError)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	writer.WriteHeader(http.StatusCreated)
	_ = json.NewEncoder(writer).Encode(book)
}

func (handler *Handler) List(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	books, err := handler.repository.List(request.Context(), userID)
	if err != nil {
		http.Error(writer, "could not load library", http.StatusInternalServerError)
		return
	}
	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(map[string]any{"books": books})
}

func (handler *Handler) Delete(writer http.ResponseWriter, request *http.Request) {
	userID, ok := auth.UserIDFromContext(request.Context())
	if !ok {
		http.Error(writer, "authentication required", http.StatusUnauthorized)
		return
	}
	if err := handler.repository.Delete(request.Context(), userID, chi.URLParam(request, "userBookID")); err != nil {
		http.Error(writer, "library book not found", http.StatusNotFound)
		return
	}
	writer.WriteHeader(http.StatusNoContent)
}
