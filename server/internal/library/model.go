package library

import "time"

type BookInput struct {
	ExternalID  string   `json:"id"`
	Title       string   `json:"title"`
	Authors     []string `json:"authors"`
	Description string   `json:"description"`
	FirstYear   int      `json:"first_year"`
	Language    string   `json:"language"`
	CoverURL    string   `json:"cover_url"`
	ISBN10      string   `json:"isbn_10"`
	ISBN13      string   `json:"isbn_13"`
}

type UserBook struct {
	ID         string    `json:"id"`
	ExternalID string    `json:"external_id"`
	Title      string    `json:"title"`
	Authors    []string  `json:"authors"`
	Status     string    `json:"status"`
	AddedAt    time.Time `json:"added_at"`
}
