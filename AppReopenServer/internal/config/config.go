package config

import (
	"os"
	"path/filepath"
)

// ServerRoot resolves the server directory (contains keys/ and data/).
// Priority: APPREOPEN_SERVER_ROOT env → directory containing keys/private.pem
// relative to the executable → current working directory.
func ServerRoot() string {
	if v := os.Getenv("APPREOPEN_SERVER_ROOT"); v != "" {
		return v
	}

	if root := rootFromExecutable(); root != "" {
		return root
	}

	if wd, err := os.Getwd(); err == nil {
		return wd
	}
	return "."
}

func rootFromExecutable() string {
	exe, err := os.Executable()
	if err != nil {
		return ""
	}
	exe, err = filepath.EvalSymlinks(exe)
	if err != nil {
		return ""
	}

	dir := filepath.Dir(exe)
	for i := 0; i < 4; i++ {
		if _, err := os.Stat(filepath.Join(dir, "keys", "private.pem")); err == nil {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			break
		}
		dir = parent
	}
	return ""
}
