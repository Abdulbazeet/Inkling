package library

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"
)

const maxDownloadSize int64 = 50 * 1024 * 1024

type DownloadJob struct {
	ID         string    `json:"id"`
	UserBookID string    `json:"user_book_id"`
	Format     string    `json:"format,omitempty"`
	Status     string    `json:"status"`
	FilePath   string    `json:"file_path,omitempty"`
	Error      string    `json:"error,omitempty"`
	CreatedAt  time.Time `json:"created_at"`
	UpdatedAt  time.Time `json:"updated_at"`
}

func validateDownloadURL(value string) error {
	parsed, err := url.Parse(value)
	if err != nil || parsed.Scheme != "https" {
		return errors.New("download URL must use HTTPS")
	}
	switch strings.ToLower(parsed.Hostname()) {
	case "gutenberg.org", "www.gutenberg.org", "files.gutenberg.org":
		return nil
	default:
		return errors.New("download provider is not allowed")
	}
}

func createDownloadPath(root, userID, jobID, format string) (string, error) {
	if format == "" {
		format = "bin"
	}
	format = strings.TrimPrefix(strings.ToLower(format), ".")
	if len(format) > 8 {
		return "", errors.New("invalid download format")
	}
	bytes := make([]byte, 8)
	if _, err := rand.Read(bytes); err != nil {
		return "", err
	}
	name := hex.EncodeToString(bytes) + "." + format
	directory := filepath.Join(root, userID)
	if err := os.MkdirAll(directory, 0o750); err != nil {
		return "", err
	}
	return filepath.Join(directory, jobID+"-"+name), nil
}

func downloadFile(ctx context.Context, sourceURL, target string) error {
	request, err := http.NewRequestWithContext(ctx, http.MethodGet, sourceURL, nil)
	if err != nil {
		return err
	}
	client := &http.Client{Timeout: 2 * time.Minute}
	response, err := client.Do(request)
	if err != nil {
		return err
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return fmt.Errorf("source returned status %d", response.StatusCode)
	}
	if response.ContentLength > maxDownloadSize {
		return errors.New("download exceeds 50 MB limit")
	}

	file, err := os.OpenFile(target, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0o640)
	if err != nil {
		return err
	}
	defer file.Close()
	_, err = io.Copy(file, io.LimitReader(response.Body, maxDownloadSize+1))
	if err != nil {
		return err
	}
	info, err := file.Stat()
	if err != nil {
		return err
	}
	if info.Size() > maxDownloadSize {
		return errors.New("download exceeds 50 MB limit")
	}
	return nil
}
