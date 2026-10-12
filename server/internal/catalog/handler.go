package catalog

import (
	"encoding/json"
	"net/http"
	"strconv"
)

type Handler struct{ service *SearchService }

func NewHandler(service *SearchService) *Handler { return &Handler{service: service} }

func (handler *Handler) Search(writer http.ResponseWriter, request *http.Request) {
	limit, _ := strconv.Atoi(request.URL.Query().Get("limit"))
	books, err := handler.service.Search(request.URL.Query().Get("q"), limit)
	if err != nil {
		status := http.StatusBadRequest
		if err.Error() == "catalog search failed" {
			status = http.StatusBadGateway
		}
		http.Error(writer, err.Error(), status)
		return
	}

	writer.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(writer).Encode(map[string]any{"books": books})
}
