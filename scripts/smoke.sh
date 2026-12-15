#!/bin/sh
# smoke.sh <binary> — the built binary's CLI contract, asserted on the real
# process. The one implementation: build.yml's extras job runs it on both OS
# legs (the binary that ships runs on darwin) and scripts/check.sh runs it
# locally, so an assertion added here runs in both.
set -eu
BIN="${1:?usage: sh scripts/smoke.sh <binary>}"
case "$BIN" in
  /*) ;;
  *) BIN="$(pwd)/$BIN" ;;
esac

echo "→ smoke: version / --version / --help"
"$BIN" version >/dev/null
"$BIN" version --json | grep -q '"version":'
"$BIN" --version >/dev/null
"$BIN" --help >/dev/null

# A usage error exits 2 — the CODE is the assertion, not merely non-zero — and
# writes nothing to stdout: stdout is the payload a caller parses, and the one
# diagnostic line belongs on stderr.
echo "→ smoke: usage errors exit 2 with an empty stdout"
for args in "" "no-such-command" "version --yaml"; do
  rc=0
  # shellcheck disable=SC2086 # word-split on purpose; the empty case passes no argument
  out="$("$BIN" $args 2>/dev/null)" || rc=$?
  if [ "$rc" -ne 2 ]; then
    echo "  expected exit 2 (usage) for 'stile $args', got $rc" >&2
    exit 1
  fi
  if [ -n "$out" ]; then
    echo "  'stile $args' wrote to stdout on a usage error: $out" >&2
    exit 1
  fi
done
