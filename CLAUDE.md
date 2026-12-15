# CLAUDE.md — stile

stile is an MCP server (Go) that lets a Claude project chat reach a furrow
board through a custom connector. What it does today and what is planned:
[README.md](README.md).

## Where this repo stands (read first)

- **stile is a CLI/JSON client of furrow.** It does **not import** furrow's Go
  packages. That is the arrangement written down in
  [furrow's non-goals](https://github.com/akira-toriyama/furrow/blob/main/docs/non-goals.md);
  the TUI sibling [ridge](https://github.com/akira-toriyama/ridge) follows the
  same contract.
- **Logic has one home: furrow.** stile adds no board rule, no query grammar
  and no merge logic. When a tool needs something furrow does not print, send
  a PR to furrow.
- **Tasks live on the furrow board** in
  [akira-toriyama/projects](https://github.com/akira-toriyama/projects).
  GitHub issues are not used.

## Layout (dependency rule: cmd → cli → version; version imports nothing local)

- `cmd/stile/main.go` — thin entry; just `os.Exit(cli.Execute())`.
- `internal/cli` — the command-line adapter: arguments, streams, exit-code
  contract. The standard library's `flag` parses; there is no CLI framework.
- `internal/version` — build identity (ldflags-injected, VCS fallback).

Layer contracts are canonical in each package's head doc comment.

## Conventions

- **Verify with `sh scripts/check.sh`** (module hygiene / build / vet / gofmt /
  `test -race` / lint / smoke). Green here ⇒ green CI.
- House style follows the go-dev skill: thin main + `internal/`, typed exit
  codes, stdlib-only tests (no testify, no `t.Parallel()`).
- **Exit codes:** `0` ok · `2` usage/validation · `3` internal/IO. Errors go to
  **stderr** only; stdout stays pure data.
- **A new dependency needs a reason in the pull request.** The module has
  none today.
- **Commits:** gitmoji-driven. Do not recite the format — open
  [CONTRIBUTING](https://github.com/akira-toriyama/.github/blob/main/CONTRIBUTING.md)
  → `glyph.toml`. Before pushing: `glyph lint --range origin/main..HEAD`. The
  commit-msg hook (`git config core.hooksPath scripts/hooks`) runs
  `glyph lint --stdin` and skips with a note when `glyph` is not on PATH.
- **Docs:** English-only and code-first — follow the fleet
  [doc-consistency policy](https://github.com/akira-toriyama/.github/blob/main/docs/doc-consistency-policy.md)
  (no stored translations; truth lives in the code/CLI, docs point to it).
- **Third-party GitHub Actions are pinned to a commit SHA** with a `# vX`
  comment (Dependabot bumps them).

## Fleet-managed files (do not hand-edit here)

Any file whose header reads `Canonical standard file managed by fleet-sync` is
distributed by the org `.github` repo and overwritten on its next run — edit
the canonical copy there. The authoritative list is the `MANIFEST=` line in
`.github/.github/workflows/fleet-sync.yml`. `build.yml` and `govulncheck.yml`
carry no fleet header and are the repo-local, editable workflows.
