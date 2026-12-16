#!/bin/sh
# check.sh — the full local verification, runnable by you or by Claude Code with
# no TTY. Mirrors what .github/workflows/build.yml enforces in CI (the hub go-ci
# reusable: module hygiene / build / vet / race-test with coverage / lint; the
# extras job: docs guard / smoke; the release-dryrun job; govulncheck.yml), so a
# green run here means a green CI. Like CI (setup-go with go-version-file:
# go.mod), it leaves GOTOOLCHAIN unset so go honors go.mod's `toolchain` line.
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

echo "→ go test -race (+ coverage)"
go test -race -covermode=atomic -coverprofile=coverage.out ./...
go tool cover -func=coverage.out | tail -1

if command -v golangci-lint >/dev/null 2>&1; then
	# The list is the hub go-ci.yml LINT_FLOOR, byte for byte. A bare
	# `golangci-lint run` covers a smaller set than CI does.
	echo "→ golangci-lint"
	golangci-lint run --enable=errcheck,govet,ineffassign,misspell,revive,staticcheck,unconvert,unused,gosec ./...
else
	echo "→ golangci-lint (skipped — not installed; CI runs it)"
fi

# build.sh is the checkout build (version, commit and date stamped from git), so
# building through it here is what keeps it working.
echo "→ build binary for live checks (sh build.sh)"
sh build.sh
BIN="$(pwd)/bin/stile"
head="$(git rev-parse --short=12 HEAD)"
if ! "$BIN" version | grep -q "($head"; then
	echo "build.sh: 'stile version' does not name HEAD ($head): $("$BIN" version)" >&2
	exit 1
fi

if command -v govulncheck >/dev/null 2>&1; then
	# CI's go-vuln reusable scans both the source and the compiled binary.
	echo "→ govulncheck ./... (source)"
	govulncheck ./...
	echo "→ govulncheck -mode binary"
	govulncheck -mode binary "$BIN"
else
	echo "→ govulncheck (skipped — not installed; CI runs it)"
fi

# The release pipeline runs only on a tag, so a defect in .goreleaser.yaml would
# otherwise surface after the tag is pushed. build.yml's release-dryrun job runs
# this on every pull request; this is its local mirror.
if command -v goreleaser >/dev/null 2>&1; then
	echo "→ release dry run (goreleaser snapshot + artifact assertions)"
	log="$(mktemp)"
	if ! goreleaser release --snapshot --clean --skip=publish,announce >"$log" 2>&1; then
		cat "$log" >&2
		rm -f "$log"
		exit 1
	fi
	rm -f "$log"
	sh scripts/check-release-artifacts.sh dist
else
	echo "→ release dry run (skipped — goreleaser not installed; CI runs it)"
fi

echo "→ docs guard (README version-agnostic, its stile invocations ⇄ --help)"
sh scripts/check-docs.sh "$BIN"

# The checks themselves live in scripts/smoke.sh, shared with build.yml.
sh scripts/smoke.sh "$BIN"
echo "✓ all checks passed"
