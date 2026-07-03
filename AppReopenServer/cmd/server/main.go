package main

import (
	"log"
	"net/http"
	"os"
	"path/filepath"

	"appreopen/license-server/internal/config"
	"appreopen/license-server/internal/db"
	"appreopen/license-server/internal/handler"
	"appreopen/license-server/internal/license"
)

func main() {
	port := envOr("PORT", "8787")
	rootDir := config.ServerRoot()

	dataDir := filepath.Join(rootDir, "data")
	keyPath := filepath.Join(rootDir, "keys", "private.pem")

	store, err := db.Open(dataDir)
	if err != nil {
		log.Fatalf("open db: %v", err)
	}
	defer store.Close()

	lic, err := license.NewService(keyPath)
	if err != nil {
		log.Fatalf("load license key: %v", err)
	}

	mux := http.NewServeMux()
	handler.New(store, lic).Register(mux)

	addr := "0.0.0.0:" + port
	log.Printf("License server listening on http://127.0.0.1:%s (root=%s)", port, rootDir)
	if err := http.ListenAndServe(addr, withCORS(mux)); err != nil {
		log.Fatalf("server stopped: %v", err)
	}
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

func withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
