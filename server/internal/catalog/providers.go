package catalog

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

type HTTPProvider struct {
	client *http.Client
}

func NewHTTPProvider() *HTTPProvider {
	return &HTTPProvider{client: &http.Client{Timeout: 8 * time.Second}}
}

type openLibraryResponse struct {
	Docs []struct {
		Key             string   `json:"key"`
		Title           string   `json:"title"`
		Authors         []string `json:"author_name"`
		FirstYear       int      `json:"first_publish_year"`
		ISBN            []string `json:"isbn"`
		CoverEditionKey string   `json:"cover_edition_key"`
	} `json:"docs"`
}

func (provider *HTTPProvider) SearchOpenLibrary(query string, limit int) ([]Book, error) {
	endpoint := "https://openlibrary.org/search.json?q=" + url.QueryEscape(query) +
		"&limit=" + strconv.Itoa(limit)
	var payload openLibraryResponse
	if err := provider.getJSON(endpoint, &payload); err != nil {
		return nil, err
	}

	books := make([]Book, 0, len(payload.Docs))
	for _, item := range payload.Docs {
		isbn10, isbn13 := splitISBNs(item.ISBN)
		coverURL := ""
		if item.CoverEditionKey != "" {
			coverURL = "https://covers.openlibrary.org/b/olid/" + item.CoverEditionKey + "-L.jpg"
		}
		books = append(books, Book{
			ID:        "openlibrary:" + item.Key,
			Title:     item.Title,
			Authors:   item.Authors,
			FirstYear: item.FirstYear,
			CoverURL:  coverURL,
			ISBN10:    isbn10,
			ISBN13:    isbn13,
			Source:    "openlibrary",
		})
	}
	return books, nil
}

type googleBooksResponse struct {
	Items []struct {
		ID         string `json:"id"`
		VolumeInfo struct {
			Title         string   `json:"title"`
			Authors       []string `json:"authors"`
			Description   string   `json:"description"`
			PublishedDate string   `json:"publishedDate"`
			Language      string   `json:"language"`
			ImageLinks    struct {
				Thumbnail string `json:"thumbnail"`
			} `json:"imageLinks"`
			Identifiers []struct {
				Type       string `json:"type"`
				Identifier string `json:"identifier"`
			} `json:"industryIdentifiers"`
		} `json:"volumeInfo"`
	} `json:"items"`
}

func (provider *HTTPProvider) SearchGoogleBooks(query string, limit int) ([]Book, error) {
	endpoint := "https://www.googleapis.com/books/v1/volumes?q=" + url.QueryEscape(query) +
		"&maxResults=" + strconv.Itoa(limit)
	var payload googleBooksResponse
	if err := provider.getJSON(endpoint, &payload); err != nil {
		return nil, err
	}

	books := make([]Book, 0, len(payload.Items))
	for _, item := range payload.Items {
		isbn10, isbn13 := "", ""
		for _, identifier := range item.VolumeInfo.Identifiers {
			switch identifier.Type {
			case "ISBN_10":
				isbn10 = identifier.Identifier
			case "ISBN_13":
				isbn13 = identifier.Identifier
			}
		}
		books = append(books, Book{
			ID:          "google:" + item.ID,
			Title:       item.VolumeInfo.Title,
			Authors:     item.VolumeInfo.Authors,
			Description: item.VolumeInfo.Description,
			FirstYear:   parseYear(item.VolumeInfo.PublishedDate),
			Language:    item.VolumeInfo.Language,
			CoverURL:    item.VolumeInfo.ImageLinks.Thumbnail,
			ISBN10:      isbn10,
			ISBN13:      isbn13,
			Source:      "google_books",
		})
	}
	return books, nil
}

func (provider *HTTPProvider) getJSON(endpoint string, target any) error {
	response, err := provider.client.Get(endpoint)
	if err != nil {
		return err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return fmt.Errorf("catalog provider returned status %d", response.StatusCode)
	}
	return json.NewDecoder(response.Body).Decode(target)
}

func splitISBNs(values []string) (string, string) {
	isbn10, isbn13 := "", ""
	for _, value := range values {
		switch len(strings.ReplaceAll(value, "-", "")) {
		case 10:
			if isbn10 == "" {
				isbn10 = value
			}
		case 13:
			if isbn13 == "" {
				isbn13 = value
			}
		}
	}
	return isbn10, isbn13
}

func parseYear(value string) int {
	if len(value) < 4 {
		return 0
	}
	year, _ := strconv.Atoi(value[:4])
	return year
}
