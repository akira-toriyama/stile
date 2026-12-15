#!/bin/sh
# check-docs.sh <binary> — README hygiene guard. The CLI is the source of truth
# (the fleet doc-consistency policy: akira-toriyama/.github,
# docs/doc-consistency-policy.md), so the README points to `stile --help` and
# this guard holds the two claims it still makes by hand:
#   1. README.md names no release version (v1.2.3 / 1.2.3): docs link to the
#      Releases page instead, so they never rot as versions advance. An IPv4
#      address such as 127.0.0.1 is not a version, and a two-part number like
#      Go's 1.26 is allowed.
#   2. Every stile invocation in README.md's sh code blocks names a command that
#      `stile --help` lists under "Commands:", and only flags that `stile --help`
#      names. A README that teaches a command the binary no longer has fails
#      here, not in a reader's terminal. A flag value or an argument that is not
#      a flag is not checked.
# Used by scripts/check.sh and the CI extras job (Linux leg).
set -eu
BIN="${1:?usage: sh scripts/check-docs.sh <binary>}"
case "$BIN" in
  /*) ;;
  *) BIN="$(pwd)/$BIN" ;;
esac
cd "$(dirname "$0")/.."
fail=0

if [ ! -f README.md ]; then
  echo "✖ missing README.md" >&2
  exit 1
fi

# 1. version-agnostic
if hits=$(grep -nE '(^|[^0-9.])v?[0-9]+\.[0-9]+\.[0-9]+($|[^0-9.]|\.[^0-9])' README.md); then
  echo "✖ README.md hardcodes a release version (keep docs version-agnostic — link to Releases):" >&2
  echo "$hits" >&2
  fail=1
fi

# 2. invocations ⇄ --help
help="$("$BIN" --help)"
commands="$(printf '%s\n' "$help" | awk '/^Commands:$/{f=1;next} f && /^$/{exit} f {print $1}')"
if [ -z "$commands" ]; then
  echo "✖ could not read a \"Commands:\" section from 'stile --help'" >&2
  exit 1
fi

# The lines inside ```sh fences, comments dropped, whose command is stile (as
# `stile` or as a path ending in /stile) — not a line that only names the
# binary, such as `go build -o bin/stile`.
invocations="$(awk '/^```sh$/{f=1;next} /^```$/{f=0} f' README.md \
  | sed 's/[[:space:]]#.*$//' \
  | grep -E '^[[:space:]]*([^[:space:]]*/)?stile([[:space:]]|$)' || true)"
if [ -z "$invocations" ]; then
  echo "✖ README.md's sh code blocks run stile nowhere — the Quickstart lost its examples" >&2
  fail=1
fi

printf '%s\n' "$invocations" | while IFS= read -r line; do
  [ -n "$line" ] || continue
  # The words after the stile token.
  args="$(printf '%s\n' "$line" | sed -E 's#^[[:space:]]*([^[:space:]]*/)?stile##')"
  first=1
  for word in $args; do
    case "$word" in
      -*)
        flag="${word%%=*}"
        if ! printf '%s\n' "$help" | grep -qE -- "(^|[^a-z-])${flag}([^a-z-]|\$)"; then
          echo "✖ README.md runs 'stile ... $flag', but 'stile --help' names no such flag: $line" >&2
          exit 1
        fi
        ;;
      *)
        if [ "$first" -eq 1 ] && ! printf '%s\n' "$commands" | grep -qx -- "$word"; then
          echo "✖ README.md runs 'stile $word', but 'stile --help' lists no such command: $line" >&2
          exit 1
        fi
        ;;
    esac
    first=0
  done
done || fail=1

[ "$fail" -eq 0 ] && echo "✓ docs guard passed"
exit "$fail"
