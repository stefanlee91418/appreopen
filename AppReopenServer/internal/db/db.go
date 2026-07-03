package db

import (
	"database/sql"
	"fmt"
	"os"
	"path/filepath"
	"time"

	_ "modernc.org/sqlite"
)

type Record struct {
	ID          int64
	CodeHash    string
	Status      string
	DeviceID    sql.NullString
	DeviceName  sql.NullString
	ActivatedAt sql.NullString
	MaxDevices  int
}

type Result struct {
	Record *Record
	Error  string
}

type Store struct {
	db *sql.DB
}

func Open(dataDir string) (*Store, error) {
	if err := os.MkdirAll(dataDir, 0o755); err != nil {
		return nil, err
	}
	dbPath := filepath.Join(dataDir, "license.db")
	db, err := sql.Open("sqlite", dbPath)
	if err != nil {
		return nil, err
	}
	store := &Store{db: db}
	if err := store.migrate(); err != nil {
		_ = db.Close()
		return nil, err
	}
	return store, nil
}

func (s *Store) Close() error {
	return s.db.Close()
}

func (s *Store) migrate() error {
	_, err := s.db.Exec(`
		CREATE TABLE IF NOT EXISTS activation_codes (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			code_hash TEXT NOT NULL UNIQUE,
			status TEXT NOT NULL DEFAULT 'unused',
			device_id TEXT,
			device_name TEXT,
			activated_at TEXT,
			max_devices INTEGER NOT NULL DEFAULT 1,
			created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
		);
	`)
	return err
}

func (s *Store) FindByCodeHash(codeHash string) (*Record, error) {
	row := s.db.QueryRow(`
		SELECT id, code_hash, status, device_id, device_name, activated_at, max_devices
		FROM activation_codes WHERE code_hash = ?
	`, codeHash)
	return scanRecord(row)
}

func (s *Store) InsertCode(codeHash string, maxDevices int) error {
	_, err := s.db.Exec(
		`INSERT INTO activation_codes (code_hash, max_devices) VALUES (?, ?)`,
		codeHash, maxDevices,
	)
	return err
}

func (s *Store) Activate(codeHash, deviceID, deviceName string) Result {
	tx, err := s.db.Begin()
	if err != nil {
		return Result{Error: "SERVER_ERROR"}
	}
	defer func() { _ = tx.Rollback() }()

	record, err := findByCodeHashTx(tx, codeHash)
	if err != nil {
		return Result{Error: "INVALID_CODE"}
	}
	if record.Status == "revoked" {
		return Result{Error: "REVOKED"}
	}

	now := time.Now().UTC().Format("2006-01-02T15:04:05.000Z")

	switch record.Status {
	case "unused":
		_, err = tx.Exec(`
			UPDATE activation_codes
			SET status = 'active', device_id = ?, device_name = ?, activated_at = ?
			WHERE code_hash = ?
		`, deviceID, deviceName, now, codeHash)
	case "active":
		if !record.DeviceID.Valid || record.DeviceID.String != deviceID {
			return Result{Error: "DEVICE_MISMATCH"}
		}
		_, err = tx.Exec(`
			UPDATE activation_codes SET device_name = ? WHERE code_hash = ?
		`, deviceName, codeHash)
	default:
		return Result{Error: "INVALID_CODE"}
	}
	if err != nil {
		return Result{Error: "SERVER_ERROR"}
	}
	if err := tx.Commit(); err != nil {
		return Result{Error: "SERVER_ERROR"}
	}

	updated, err := s.FindByCodeHash(codeHash)
	if err != nil {
		return Result{Error: "SERVER_ERROR"}
	}
	return Result{Record: updated}
}

func (s *Store) Deactivate(codeHash, deviceID string) Result {
	record, err := s.FindByCodeHash(codeHash)
	if err != nil {
		return Result{Error: "INVALID_CODE"}
	}
	if record.Status != "active" {
		return Result{Error: "NOT_ACTIVE"}
	}
	if !record.DeviceID.Valid || record.DeviceID.String != deviceID {
		return Result{Error: "DEVICE_MISMATCH"}
	}

	_, err = s.db.Exec(`
		UPDATE activation_codes
		SET status = 'unused', device_id = NULL, device_name = NULL, activated_at = NULL
		WHERE code_hash = ?
	`, codeHash)
	if err != nil {
		return Result{Error: "SERVER_ERROR"}
	}
	return Result{}
}

func (s *Store) Heartbeat(codeHash, deviceID string) Result {
	record, err := s.FindByCodeHash(codeHash)
	if err != nil {
		return Result{Error: "INVALID_CODE"}
	}
	if record.Status == "revoked" {
		return Result{Error: "REVOKED"}
	}
	if record.Status != "active" || !record.DeviceID.Valid || record.DeviceID.String != deviceID {
		return Result{Error: "DEVICE_MISMATCH"}
	}
	return Result{Record: record}
}

func findByCodeHashTx(tx *sql.Tx, codeHash string) (*Record, error) {
	row := tx.QueryRow(`
		SELECT id, code_hash, status, device_id, device_name, activated_at, max_devices
		FROM activation_codes WHERE code_hash = ?
	`, codeHash)
	return scanRecord(row)
}

func scanRecord(row *sql.Row) (*Record, error) {
	var r Record
	err := row.Scan(
		&r.ID, &r.CodeHash, &r.Status,
		&r.DeviceID, &r.DeviceName, &r.ActivatedAt, &r.MaxDevices,
	)
	if err == sql.ErrNoRows {
		return nil, fmt.Errorf("not found")
	}
	if err != nil {
		return nil, err
	}
	return &r, nil
}
