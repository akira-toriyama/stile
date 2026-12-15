#!/bin/sh
# check.sh — the full local verification, runnable by you or by Claude Code with
# no TTY. Mirrors what .github/workflows/build.yml enforces in CI (the hub go-ci
# reusable: module hygiene / build / vet / race-test / lint), so a green run here
# means a green CI. Like CI (setup-go with go-version-file: go.mod), it leaves
# GOTOOLCHAIN unset so go honors go.mod's `toolchain` line.
#
# Deliberate deltas from CI, named so "mirror" stays honest:
#   + gofmt guard        (CI has no format step; false-red only, cheap)
#   - go-bite            (needs a BASE..HEAD pair; inherently CI-only)
#   - linux+macos matrix (this machine's OS only)
set -eu
cd "$(dirname "$0")/.."

# Module hygiene: `-diff` prints the needed changes and exits non-zero without
# touching the files, so this is a pure gate under `set -e`.
echo "→ go mod tidy -diff && go mod verify"
go mod tidy -diff
go mod verify

echo "→ go build"
go build ./...

echo "→ go vet"
go vet ./...

echo "→ gofmt"
fmt_out="$(gofmt -l .)"
if [ -n "$fmt_out" ]; then
	printf '%s\n' "$fmt_out"
	echo "gofmt: files need formatting" >&2
	exit 1
fi

echo "→ go test -race"
go test -race ./...

if command -v golangci-lint >/dev/null 2>&1; then
	# The list is the hub go-ci.yml LINT_FLOOR, byte for byte. A bare
	# `golangci-lint run` covers a smaller set than CI does.
	echo "→ golangci-lint"
	golangci-lint run --enable=errcheck,govet,ineffassign,misspell,revive,staticcheck,unconvert,unused,gosec ./...
else
	echo "→ golangci-lint (skipped — not installed; CI runs it)"
fi

echo "→ build binary for live checks"
go build -o bin/stile ./cmd/stile
BIN="$(pwd)/bin/stile"

if command -v govulncheck >/dev/null 2>&1; then
	# CI's go-vuln reusable scans both the source and the compiled binary.
	echo "→ govulncheck ./... (source)"
	govulncheck ./...
	echo "→ govulncheck -mode binary"
	govulncheck -mode binary "$BIN"
else
	echo "→ govulncheck (skipped — not installed; CI runs it)"
fi

echo "→ smoke: version / --version / --help / usage errors"
"$BIN" version >/dev/null
"$BIN" version --json >/dev/null
"$BIN" --version >/dev/null
"$BIN" --help >/dev/null
# No command and an unknown command must exit 2 (usage), not crash.
for args in "" "no-such-command"; do
	rc=0
	# shellcheck disable=SC2086 # the empty case must pass no argument at all
	"$BIN" $args >/dev/null 2>&1 || rc=$?
	if [ "$rc" -ne 2 ]; then
		echo "  expected exit 2 for 'stile $args', got $rc" >&2
		exit 1
	fi
done
echo "✓ all checks passed"
