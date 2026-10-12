package reader

import "time"

type Progress struct {
	UserBookID string    `json:"user_book_id"`
	Position   string    `json:"position"`
	Percent    float32   `json:"percent"`
	DeviceID   string    `json:"device_id,omitempty"`
	UpdatedAt  time.Time `json:"updated_at"`
}
