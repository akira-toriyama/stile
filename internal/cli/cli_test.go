package cli

import (
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"strings"
	"testing"

	"github.com/akira-toriyama/stile/internal/version"
)

func TestExecute_ExitCodes(t *testing.T) {
	cases := []struct {
		name       string
		args       []string
		wantCode   int
		wantStdout string // substring; "" means stdout must be empty
		wantStderr string // substring; "" means stderr must be empty
	}{
		{name: "no command is a usage error", args: nil, wantCode: codeUsage, wantStderr: "a command is required"},
		{name: "unknown command is a usage error", args: []string{"serve-nothing"}, wantCode: codeUsage, wantStderr: `unknown command "serve-nothing"`},
		{name: "help", args: []string{"help"}, wantCode: codeOK, wantStdout: "Usage:"},
		{name: "--help", args: []string{"--help"}, wantCode: codeOK, wantStdout: "Usage:"},
		{name: "-h", args: []string{"-h"}, wantCode: codeOK, wantStdout: "Usage:"},
		{name: "--version", args: []string{"--version"}, wantCode: codeOK, wantStdout: "stile " + version.Version},
		{name: "-v", args: []string{"-v"}, wantCode: codeOK, wantStdout: "stile " + version.Version},
		{name: "version", args: []string{"version"}, wantCode: codeOK, wantStdout: "stile " + version.Version},
		{name: "version rejects an unknown flag", args: []string{"version", "--yaml"}, wantCode: codeUsage, wantStderr: "version:"},
		{name: "version rejects a positional argument", args: []string{"version", "extra"}, wantCode: codeUsage, wantStderr: `unexpected argument "extra"`},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			var stdout, stderr bytes.Buffer
			got := execute(c.args, &stdout, &stderr)
			if got != c.wantCode {
				t.Fatalf("exit code = %d, want %d (stderr: %q)", got, c.wantCode, stderr.String())
			}
			checkStream(t, "stdout", stdout.String(), c.wantStdout)
			checkStream(t, "stderr", stderr.String(), c.wantStderr)
		})
	}
}

// --help is the one place the exit-code contract is written down (the README
// points to it), so every code must appear there beside its meaning.
func TestExecute_HelpDocumentsExitCodes(t *testing.T) {
	var stdout, stderr bytes.Buffer
	if got := execute([]string{"--help"}, &stdout, &stderr); got != codeOK {
		t.Fatalf("exit code = %d, want %d (stderr: %q)", got, codeOK, stderr.String())
	}
	for _, want := range []string{
		fmt.Sprintf("  %d  ok\n", codeOK),
		fmt.Sprintf("  %d  usage or validation error\n", codeUsage),
		fmt.Sprintf("  %d  internal or I/O error\n", codeInternal),
	} {
		if !strings.Contains(stdout.String(), want) {
			t.Errorf("--help does not document %q:\n%s", want, stdout.String())
		}
	}
}

func checkStream(t *testing.T, name, got, want string) {
	t.Helper()
	if want == "" {
		if got != "" {
			t.Errorf("%s = %q, want empty", name, got)
		}
		return
	}
	if !strings.Contains(got, want) {
		t.Errorf("%s = %q, want it to contain %q", name, got, want)
	}
}

func TestExecute_VersionJSON(t *testing.T) {
	var stdout, stderr bytes.Buffer
	if got := execute([]string{"version", "--json"}, &stdout, &stderr); got != codeOK {
		t.Fatalf("exit code = %d, want %d (stderr: %q)", got, codeOK, stderr.String())
	}
	var info version.Info
	if err := json.Unmarshal(stdout.Bytes(), &info); err != nil {
		t.Fatalf("stdout is not one JSON object: %v (%q)", err, stdout.String())
	}
	if info.Version != version.Version {
		t.Errorf("version = %q, want %q", info.Version, version.Version)
	}
	if info.Go == "" {
		t.Error("go is empty, want the runtime version")
	}
	if stderr.Len() != 0 {
		t.Errorf("stderr = %q, want empty", stderr.String())
	}
}

type failingWriter struct{}

func (failingWriter) Write([]byte) (int, error) { return 0, errors.New("closed pipe") }

// A JSON payload that cannot be written is an I/O failure, not a usage error.
func TestExecute_VersionJSON_WriteFailureIsInternal(t *testing.T) {
	var stderr bytes.Buffer
	if got := execute([]string{"version", "--json"}, failingWriter{}, &stderr); got != codeInternal {
		t.Fatalf("exit code = %d, want %d", got, codeInternal)
	}
	if !strings.Contains(stderr.String(), "closed pipe") {
		t.Errorf("stderr = %q, want it to name the write error", stderr.String())
	}
}
