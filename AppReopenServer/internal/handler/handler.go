package handler

import (
	"encoding/json"
	"log"
	"net/http"
	"strings"

	"appreopen/license-server/internal/db"
	"appreopen/license-server/internal/license"
)

type Handler struct {
	store   *db.Store
	license *license.Service
}

func New(store *db.Store, lic *license.Service) *Handler {
	return &Handler{store: store, license: lic}
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("/health", h.health)
	mux.HandleFunc("/api/v1/license/activate", h.activate)
	mux.HandleFunc("/api/v1/license/deactivate", h.deactivate)
	mux.HandleFunc("/api/v1/license/heartbeat", h.heartbeat)
}

func (h *Handler) health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{
		"ok":      true,
		"service": "appreopen-license-server",
	})
}

type activateRequest struct {
	Code       string `json:"code"`
	DeviceID   string `json:"deviceId"`
	DeviceName string `json:"deviceName"`
	AppVersion string `json:"appVersion"`
}

type errorResponse struct {
	Error   string `json:"error"`
	Message string `json:"message,omitempty"`
}

type activateResponse struct {
	License   license.Payload `json:"license"`
	Signature string          `json:"signature"`
	Canonical string          `json:"canonical"`
}

func (h *Handler) activate(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "METHOD_NOT_ALLOWED", "")
		return
	}

	var req activateRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "INVALID_JSON", "")
		return
	}

	if req.Code == "" || req.DeviceID == "" || req.DeviceName == "" {
		writeError(w, http.StatusBadRequest, "MISSING_FIELDS", "")
		return
	}
	if !license.IsValidCodeFormat(req.Code) {
		writeError(w, http.StatusBadRequest, "INVALID_FORMAT", "")
		return
	}
	if len(req.DeviceID) < 32 {
		writeError(w, http.StatusBadRequest, "INVALID_DEVICE", "")
		return
	}

	result := h.store.Activate(license.HashCode(req.Code), req.DeviceID, req.DeviceName)
	switch result.Error {
	case "INVALID_CODE":
		log.Printf("[activate] INVALID_CODE hash=%s code=%s", license.HashCode(req.Code)[:12], license.MaskCode(req.Code))
		writeError(w, http.StatusNotFound, "INVALID_CODE", "激活码无效")
		return
	case "REVOKED":
		writeError(w, http.StatusForbidden, "REVOKED", "激活码已被吊销")
		return
	case "DEVICE_MISMATCH":
		writeError(w, http.StatusForbidden, "DEVICE_MISMATCH", "该激活码已绑定其他设备，无法二次激活")
		return
	case "SERVER_ERROR":
		writeError(w, http.StatusInternalServerError, "SERVER_ERROR", "服务器内部错误")
		return
	}

	payload := h.license.BuildPayload(result.Record, req.Code)
	canonical, err := license.CanonicalJSON(payload)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "SERVER_ERROR", "签名失败")
		return
	}
	signature, err := h.license.Sign(payload)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "SERVER_ERROR", "签名失败")
		return
	}

	appVersion := req.AppVersion
	if appVersion == "" {
		appVersion = "-"
	}
	log.Printf("[activate] device=%s code=%s app=%s", req.DeviceName, payload.ActivationCodeMask, appVersion)
	writeJSON(w, http.StatusOK, activateResponse{License: payload, Signature: signature, Canonical: canonical})
}

type deactivateRequest struct {
	Code     string `json:"code"`
	DeviceID string `json:"deviceId"`
}

func (h *Handler) deactivate(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "METHOD_NOT_ALLOWED", "")
		return
	}

	var req deactivateRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "INVALID_JSON", "")
		return
	}
	if req.Code == "" || req.DeviceID == "" {
		writeError(w, http.StatusBadRequest, "MISSING_FIELDS", "")
		return
	}

	result := h.store.Deactivate(license.HashCode(req.Code), req.DeviceID)
	switch result.Error {
	case "INVALID_CODE":
		writeError(w, http.StatusNotFound, "INVALID_CODE", "激活码无效")
		return
	case "NOT_ACTIVE":
		writeError(w, http.StatusBadRequest, "NOT_ACTIVE", "激活码未绑定设备")
		return
	case "DEVICE_MISMATCH":
		writeError(w, http.StatusForbidden, "DEVICE_MISMATCH", "只能在本机解绑")
		return
	case "SERVER_ERROR":
		writeError(w, http.StatusInternalServerError, "SERVER_ERROR", "服务器内部错误")
		return
	}

	shortID := req.DeviceID
	if len(shortID) > 12 {
		shortID = shortID[:12] + "..."
	}
	log.Printf("[deactivate] deviceId=%s", shortID)
	writeJSON(w, http.StatusOK, map[string]bool{"ok": true})
}

type heartbeatRequest struct {
	Code     string `json:"code"`
	DeviceID string `json:"deviceId"`
}

func (h *Handler) heartbeat(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeError(w, http.StatusMethodNotAllowed, "METHOD_NOT_ALLOWED", "")
		return
	}

	var req heartbeatRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		writeError(w, http.StatusBadRequest, "INVALID_JSON", "")
		return
	}
	if req.Code == "" || req.DeviceID == "" {
		writeError(w, http.StatusBadRequest, "MISSING_FIELDS", "")
		return
	}

	result := h.store.Heartbeat(license.HashCode(req.Code), req.DeviceID)
	switch result.Error {
	case "INVALID_CODE":
		writeError(w, http.StatusNotFound, "INVALID_CODE", "")
		return
	case "REVOKED":
		writeError(w, http.StatusForbidden, "REVOKED", "")
		return
	case "DEVICE_MISMATCH":
		writeError(w, http.StatusForbidden, "DEVICE_MISMATCH", "")
		return
	}

	writeJSON(w, http.StatusOK, map[string]bool{"ok": true})
}

func writeJSON(w http.ResponseWriter, status int, payload any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(payload)
}

func writeError(w http.ResponseWriter, status int, code, message string) {
	writeJSON(w, status, errorResponse{Error: code, Message: strings.TrimSpace(message)})
}
