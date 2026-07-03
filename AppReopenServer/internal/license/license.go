package license

import (
	"bytes"
	"crypto/ed25519"
	"crypto/sha256"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"fmt"
	"os"
	"regexp"
	"sort"
	"strings"
	"time"

	"appreopen/license-server/internal/db"
)

var codePattern = regexp.MustCompile(`^[A-Z0-9]{16}$`)

type Payload struct {
	Tier               string `json:"tier"`
	DeviceID           string `json:"deviceId"`
	DeviceName         string `json:"deviceName"`
	IssuedAt           string `json:"issuedAt"`
	ActivationCodeMask string `json:"activationCodeMask"`
	MaxDevices         int    `json:"maxDevices"`
}

type Service struct {
	privateKey ed25519.PrivateKey
}

func NewService(privateKeyPath string) (*Service, error) {
	pemBytes, err := os.ReadFile(privateKeyPath)
	if err != nil {
		return nil, fmt.Errorf("read private key: %w", err)
	}
	block, _ := pem.Decode(pemBytes)
	if block == nil {
		return nil, fmt.Errorf("decode private key pem")
	}
	key, err := x509.ParsePKCS8PrivateKey(block.Bytes)
	if err != nil {
		return nil, fmt.Errorf("parse private key: %w", err)
	}
	edKey, ok := key.(ed25519.PrivateKey)
	if !ok {
		return nil, fmt.Errorf("not an ed25519 private key")
	}
	return &Service{privateKey: edKey}, nil
}

func NormalizeCode(code string) string {
	code = strings.ToUpper(strings.TrimSpace(code))
	code = strings.ReplaceAll(code, "-", "")
	return code
}

func FormatCode(code string) string {
	normalized := NormalizeCode(code)
	if len(normalized) == 0 {
		return normalized
	}
	var parts []string
	for i := 0; i < len(normalized); i += 4 {
		end := i + 4
		if end > len(normalized) {
			end = len(normalized)
		}
		parts = append(parts, normalized[i:end])
	}
	return strings.Join(parts, "-")
}

func HashCode(code string) string {
	sum := sha256.Sum256([]byte(NormalizeCode(code)))
	return fmt.Sprintf("%x", sum)
}

func IsValidCodeFormat(code string) bool {
	return codePattern.MatchString(NormalizeCode(code))
}

func MaskCode(code string) string {
	formatted := FormatCode(code)
	parts := strings.Split(formatted, "-")
	if len(parts) != 4 {
		return "****-****-****-****"
	}
	return parts[0] + "-****-****-" + parts[3]
}

func (s *Service) BuildPayload(record *db.Record, code string) Payload {
	return Payload{
		Tier:               "pro",
		DeviceID:           record.DeviceID.String,
		DeviceName:         record.DeviceName.String,
		IssuedAt:           time.Now().UTC().Format("2006-01-02T15:04:05.000Z"),
		ActivationCodeMask: MaskCode(code),
		MaxDevices:         record.MaxDevices,
	}
}

func CanonicalJSON(payload Payload) (string, error) {
	m := map[string]any{
		"activationCodeMask": payload.ActivationCodeMask,
		"deviceId":           payload.DeviceID,
		"deviceName":         payload.DeviceName,
		"issuedAt":           payload.IssuedAt,
		"maxDevices":         payload.MaxDevices,
		"tier":               payload.Tier,
	}
	keys := make([]string, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Strings(keys)

	var buf bytes.Buffer
	buf.WriteByte('{')
	for i, k := range keys {
		if i > 0 {
			buf.WriteByte(',')
		}
		keyJSON, err := json.Marshal(k)
		if err != nil {
			return "", err
		}
		valJSON, err := json.Marshal(m[k])
		if err != nil {
			return "", err
		}
		buf.Write(keyJSON)
		buf.WriteByte(':')
		buf.Write(valJSON)
	}
	buf.WriteByte('}')
	return buf.String(), nil
}

func (s *Service) Sign(payload Payload) (string, error) {
	canonical, err := CanonicalJSON(payload)
	if err != nil {
		return "", err
	}
	sig := ed25519.Sign(s.privateKey, []byte(canonical))
	return base64.StdEncoding.EncodeToString(sig), nil
}
