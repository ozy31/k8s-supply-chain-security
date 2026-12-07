// Test cases for go-http.yaml. Not part of the app module.
package fixtures

import (
	"context"
	"net/http"
	"os/exec"
	"time"
)

func servers(h http.Handler) {
	// ruleid: http-server-without-read-header-timeout
	_ = &http.Server{Addr: ":8080", Handler: h}

	// ok: http-server-without-read-header-timeout
	_ = &http.Server{Addr: ":8080", Handler: h, ReadHeaderTimeout: 5 * time.Second}

	// ruleid: http-listen-without-timeouts
	_ = http.ListenAndServe(":8080", h)
}

func commands(ctx context.Context, name string) {
	// ruleid: exec-command-with-variable
	_ = exec.Command(name, "-v")

	// ruleid: exec-command-with-variable
	_ = exec.CommandContext(ctx, name)

	// ok: exec-command-with-variable
	_ = exec.Command("git", "status")
}
