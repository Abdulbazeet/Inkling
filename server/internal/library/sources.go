package library

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"time"
)

type Source struct {
	Kind     string `json:"kind"`
	Provider string `json:"provider"`
	Format   string `json:"format,omitempty"`
	URL      string `json:"url"`
	License  string `json:"license,omitempty"`
}

type sourceResolver struct {
	client *http.Client
}

func newSourceResolver() *sourceResolver {
	return &sourceResolver{client: &http.Client{Timeout: 8 * time.Second}}
}

type gutendexResponse struct {
	Results []struct {
		Title   string            `json:"title"`
		Formats map[string]string `json:"formats"`
	} `json:"results"`
}

func (resolver *sourceResolver) Resolve(title, externalID string) ([]Source, error) {
	title = strings.TrimSpace(title)
	if title == "" {
		return nil, fmt.Errorf("title is required")
	}

	sources := make([]Source, 0)
	if strings.HasPrefix(externalID, "openlibrary:/works/") {
		workID := strings.TrimPrefix(externalID, "openlibrary:/works/")
		sources = append(sources, Source{
			Kind: "borrow", Provider: "openlibrary", URL: "https://openlibrary.org/works/" + url.PathEscape(workID),
		})
	}

	var payload gutendexResponse
	endpoint := "https://gutendex.com/books/?search=" + url.QueryEscape(title)
	response, err := resolver.client.Get(endpoint)
	if err != nil {
		if len(sources) > 0 {
			return sources, nil
		}
		return nil, err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		if len(sources) > 0 {
			return sources, nil
		}
		return nil, fmt.Errorf("source provider returned status %d", response.StatusCode)
	}
	if err := json.NewDecoder(response.Body).Decode(&payload); err != nil {
		if len(sources) > 0 {
			return sources, nil
		}
		return nil, err
	}

	for _, book := range payload.Results {
		if !strings.EqualFold(strings.TrimSpace(book.Title), title) {
			continue
		}
		if epub := book.Formats["application/epub+zip"]; epub != "" {
			sources = append(sources, Source{Kind: "free_download", Provider: "gutenberg", Format: "epub", URL: epub, License: "public_domain"})
		}
		if text := book.Formats["text/html"]; text != "" {
			sources = append(sources, Source{Kind: "preview", Provider: "gutenberg", Format: "html", URL: text, License: "public_domain"})
		}
		break
	}

	return sources, nil
}
