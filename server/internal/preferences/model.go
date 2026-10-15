package preferences

import "time"

type Preference struct {
	UserID        string     `json:"user_id"`
	DailyGoal     string     `json:"daily_goal"`
	DailyReminder bool       `json:"daily_reminder"`
	ReminderTime  *time.Time `json:"reminder_time,omitempty"`
	IsPremium     bool       `json:"is_premium"`
	PremiumType   *string    `json:"premium_type,omitempty"`
	CreatedAt     time.Time  `json:"created_at"`
	UpdatedAt     time.Time  `json:"updated_at"`
	Genre         []string   `json:"genre"`
}

type Request struct {
	DailyGoal     *string    `json:"daily_goal"`
	DailyReminder *bool      `json:"daily_reminder"`
	ReminderTime  *time.Time `json:"reminder_time"`
	IsPremium     *bool      `json:"is_premium"`
	PremiumType   *string    `json:"premium_type"`
	Genre         []string   `json:"genre"`
}
