package main

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"strconv"

	"appreopen/license-server/internal/config"
	"appreopen/license-server/internal/db"
	"appreopen/license-server/internal/license"
)

func main() {
	count := 1
	maxDevices := 1
	var customCode string

	if len(os.Args) > 1 {
		if v, err := strconv.Atoi(os.Args[1]); err == nil {
			count = v
		}
	}
	if len(os.Args) > 2 {
		if v, err := strconv.Atoi(os.Args[2]); err == nil {
			maxDevices = v
		}
	}
	if len(os.Args) > 3 {
		customCode = license.NormalizeCode(os.Args[3])
	}

	rootDir := config.ServerRoot()
	store, err := db.Open(filepath.Join(rootDir, "data"))
	if err != nil {
		log.Fatalf("open db: %v", err)
	}
	defer store.Close()

	for i := 0; i < count; i++ {
		code := customCode
		if code == "" || i > 0 {
			code = randomCode()
		}
		formatted := license.FormatCode(code)
		if err := store.InsertCode(license.HashCode(formatted), maxDevices); err != nil {
			log.Fatalf("insert code: %v", err)
		}
		fmt.Println(formatted)
	}

	fmt.Printf("\nGenerated %d code(s) in %s/data/license.db\n", count, rootDir)
}

func randomCode() string {
	buf := make([]byte, 8)
	if _, err := rand.Read(buf); err != nil {
		log.Fatalf("random: %v", err)
	}
	return hex.EncodeToString(buf)
}

