package main

import (
	"bytes"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"
)

// UT package directories allowed for on-demand .uz compression.
var allowedDirs = []string{"Maps", "System", "Textures", "Sounds", "Music"}

type config struct {
	listenAddr   string
	utDir        string
	cacheDir     string
	uccBin       string
	webhookSec string
}

func loadConfig() config {
	utDir := envOr("UT_DIR", "/app")
	return config{
		listenAddr: envOr("LISTEN_ADDR", ":8081"),
		utDir:      utDir,
		cacheDir:   envOr("CACHE_DIR", filepath.Join(utDir, "RedirectCache")),
		uccBin:     envOr("UCC_BIN", filepath.Join(utDir, "System", "ucc-bin")),
		webhookSec: os.Getenv("WEBHOOK_SECRET"),
	}
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

// fileLocks prevents duplicate concurrent ucc compress runs for the same file.
type fileLocks struct {
	mu    sync.Mutex
	locks map[string]*sync.Mutex
}

func newFileLocks() *fileLocks {
	return &fileLocks{locks: make(map[string]*sync.Mutex)}
}

func (fl *fileLocks) get(name string) *sync.Mutex {
	fl.mu.Lock()
	defer fl.mu.Unlock()
	m, ok := fl.locks[name]
	if !ok {
		m = &sync.Mutex{}
		fl.locks[name] = m
	}
	return m
}

func main() {
	cfg := loadConfig()
	if err := os.MkdirAll(cfg.cacheDir, 0o755); err != nil {
		log.Fatalf("create cache dir: %v", err)
	}

	locks := newFileLocks()
	mux := http.NewServeMux()
	if cfg.webhookSec != "" {
		mux.HandleFunc("POST /webhook", handleWebhook(cfg))
	}
	mux.HandleFunc("GET /{file}", handleRedirect(cfg, locks))

	log.Printf("ut_http_util listening on %s (ut=%s cache=%s)", cfg.listenAddr, cfg.utDir, cfg.cacheDir)
	srv := &http.Server{
		Addr:              cfg.listenAddr,
		Handler:           mux,
		ReadHeaderTimeout: 10 * time.Second,
	}
	log.Fatal(srv.ListenAndServe())
}

// handleRedirect serves cached .uz files or compresses them on first request.
func handleRedirect(cfg config, locks *fileLocks) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		name := r.PathValue("file")
		// Reject path traversal or non-.uz requests.
		if name == "" || !strings.HasSuffix(strings.ToLower(name), ".uz") ||
			strings.ContainsAny(name, "/\\") || strings.Contains(name, "..") {
			http.NotFound(w, r)
			return
		}

		rawName := name[:len(name)-3]
		switch strings.ToLower(filepath.Ext(rawName)) {
		case ".u", ".unr", ".utx", ".uax", ".umx":
		default:
			http.NotFound(w, r)
			return
		}
		cachedPath := filepath.Join(cfg.cacheDir, name)
		if _, err := os.Stat(cachedPath); err == nil {
			http.ServeFile(w, r, cachedPath)
			return
		}

		// Serialize compression per filename so concurrent joins only run ucc once.
		mu := locks.get(name)
		mu.Lock()
		defer mu.Unlock()

		// Re-check cache after acquiring the lock.
		if _, err := os.Stat(cachedPath); err == nil {
			http.ServeFile(w, r, cachedPath)
			return
		}

		srcPath, err := findSourceFile(cfg.utDir, rawName)
		if err != nil {
			http.NotFound(w, r)
			return
		}

		log.Printf("compressing %s -> %s", srcPath, cachedPath)
		if err := compressFile(cfg.uccBin, srcPath, cachedPath); err != nil {
			log.Printf("compress failed for %s: %v", srcPath, err)
			http.Error(w, "compression failed", http.StatusInternalServerError)
			return
		}

		http.ServeFile(w, r, cachedPath)
	}
}

func findSourceFile(utDir, rawName string) (string, error) {
	for _, dir := range allowedDirs {
		p := filepath.Join(utDir, dir, rawName)
		if info, err := os.Stat(p); err == nil && !info.IsDir() {
			return p, nil
		}
	}
	return "", errors.New("source file not found")
}

func compressFile(uccBin, srcPath, cachedPath string) error {
	absBin, err := filepath.Abs(uccBin)
	if err != nil {
		return err
	}
	// ucc writes "<srcPath>.uz" next to the source file.
	cmd := exec.Command(absBin, "compress", srcPath, "-nohomedir")
	cmd.Dir = filepath.Dir(absBin)
	if out, err := cmd.CombinedOutput(); err != nil {
		return errors.New(strings.TrimSpace(string(out)) + ": " + err.Error())
	}

	produced := srcPath + ".uz"
	return os.Rename(produced, cachedPath)
}

type githubPushPayload struct {
	Ref        string `json:"ref"`
	Repository struct {
		FullName string `json:"full_name"`
	} `json:"repository"`
	Commits []struct {
		Added    []string `json:"added"`
		Modified []string `json:"modified"`
	} `json:"commits"`
}

func findACEFileList(p githubPushPayload) string {
	for _, c := range p.Commits {
		for _, f := range append(c.Added, c.Modified...) {
			if strings.HasPrefix(f, "ACEFileList-") && strings.HasSuffix(f, ".txt") && !strings.ContainsAny(f, "/\\") {
				return f
			}
		}
	}
	return ""
}

// handleWebhook verifies the GitHub HMAC signature, checks whether the push
// updated a root-level ACEFileList-*.txt on main, fetches it from
// raw.githubusercontent.com, atomically replaces it in System/ if changed,
// and signals PID 1 to restart.
func handleWebhook(cfg config) http.HandlerFunc {
	client := &http.Client{Timeout: 30 * time.Second}
	return func(w http.ResponseWriter, r *http.Request) {
		body, err := io.ReadAll(io.LimitReader(r.Body, 1<<20))
		if err != nil {
			http.Error(w, "bad body", http.StatusBadRequest)
			return
		}

		if cfg.webhookSec != "" && !verifyGitHubSig(body, r.Header.Get("X-Hub-Signature-256"), cfg.webhookSec) {
			http.Error(w, "invalid signature", http.StatusUnauthorized)
			return
		}

		var payload githubPushPayload
		if err := json.Unmarshal(body, &payload); err != nil {
			http.Error(w, "invalid json", http.StatusBadRequest)
			return
		}

		fileName := findACEFileList(payload)
		if payload.Ref != "refs/heads/main" || payload.Repository.FullName == "" || fileName == "" {
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte("ignored\n"))
			return
		}

		fileListDest := filepath.Join(cfg.utDir, "System", fileName)
		fileListURL := "https://raw.githubusercontent.com/" + payload.Repository.FullName + "/main/" + fileName
		resp, err := client.Get(fileListURL)
		if err != nil || resp.StatusCode != http.StatusOK {
			log.Printf("fetch filelist failed: err=%v status=%v", err, respStatus(resp))
			if resp != nil {
				resp.Body.Close()
			}
			http.Error(w, "fetch failed", http.StatusBadGateway)
			return
		}
		defer resp.Body.Close()

		next, err := io.ReadAll(io.LimitReader(resp.Body, 4<<20))
		if err != nil {
			http.Error(w, "read failed", http.StatusBadGateway)
			return
		}

		current, _ := os.ReadFile(fileListDest)
		if bytes.Equal(current, next) {
			log.Printf("webhook: %s unchanged", fileListDest)
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte("unchanged\n"))
			return
		}

		if err := writeFileAtomic(fileListDest, next, 0o644); err != nil {
			log.Printf("write filelist failed: %v", err)
			http.Error(w, "write failed", http.StatusInternalServerError)
			return
		}
		log.Printf("webhook: updated %s (%d bytes)", fileListDest, len(next))

		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("updated\n"))

		// Signal PID 1 (UT server) to exit so Docker restarts the container with the new list.
		go func() {
			time.Sleep(500 * time.Millisecond)
			if err := syscall.Kill(1, syscall.SIGTERM); err != nil {
				log.Printf("webhook: failed to signal PID 1: %v", err)
			}
		}()
	}
}

func verifyGitHubSig(body []byte, sigHeader, secret string) bool {
	if !strings.HasPrefix(sigHeader, "sha256=") {
		return false
	}
	want, err := hex.DecodeString(strings.TrimPrefix(sigHeader, "sha256="))
	if err != nil {
		return false
	}
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write(body)
	return hmac.Equal(mac.Sum(nil), want)
}

func writeFileAtomic(dest string, data []byte, perm os.FileMode) error {
	dir := filepath.Dir(dest)
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(dir, ".tmp-*")
	if err != nil {
		return err
	}
	tmpName := tmp.Name()
	if _, err := tmp.Write(data); err != nil {
		tmp.Close()
		os.Remove(tmpName)
		return err
	}
	if err := tmp.Chmod(perm); err != nil {
		tmp.Close()
		os.Remove(tmpName)
		return err
	}
	if err := tmp.Close(); err != nil {
		os.Remove(tmpName)
		return err
	}
	return os.Rename(tmpName, dest)
}

func respStatus(resp *http.Response) int {
	if resp == nil {
		return 0
	}
	return resp.StatusCode
}
