package catalog

import (
	"errors"
	"sort"
	"strings"
	"sync"
)

type SearchService struct {
	provider *HTTPProvider
}

func NewSearchService(provider *HTTPProvider) *SearchService {
	return &SearchService{provider: provider}
}

func (service *SearchService) Search(query string, limit int) ([]Book, error) {
	query = strings.TrimSpace(query)
	if query == "" {
		return nil, errors.New("search query is required")
	}
	if limit < 1 {
		limit = 10
	}
	if limit > 40 {
		limit = 40
	}

	results := make(chan []Book, 2)
	var waitGroup sync.WaitGroup
	waitGroup.Add(2)
	go func() {
		defer waitGroup.Done()
		books, _ := service.provider.SearchOpenLibrary(query, limit)
		results <- books
	}()
	go func() {
		defer waitGroup.Done()
		books, _ := service.provider.SearchGoogleBooks(query, limit)
		results <- books
	}()
	waitGroup.Wait()
	close(results)

	books := make([]Book, 0, limit*2)
	for providerBooks := range results {
		books = append(books, providerBooks...)
	}
	if len(books) == 0 {
		return nil, errors.New("catalog search failed")
	}
	return deduplicate(books), nil
}

func deduplicate(books []Book) []Book {
	seen := make(map[string]bool)
	result := make([]Book, 0, len(books))
	for _, book := range books {
		key := book.ISBN13
		if key == "" {
			key = book.ISBN10
		}
		if key == "" {
			key = strings.ToLower(strings.TrimSpace(book.Title)) + "|" + strings.ToLower(strings.Join(book.Authors, ","))
		}
		if seen[key] || book.Title == "" {
			continue
		}
		seen[key] = true
		result = append(result, book)
	}
	sort.SliceStable(result, func(i, j int) bool { return result[i].Title < result[j].Title })
	return result
}
