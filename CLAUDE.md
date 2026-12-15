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
- `build.sh` — the checkout build into `bin/stile`, version stamped from git.
  There is no `install.sh`: the resident server comes from a GitHub release.
- `flake.nix` — `nix run` from source (reports `dev`) and the dev shell.
  `vendorHash` is `null` while the module has no dependencies.
- `.goreleaser.yaml` + `.github/workflows/release.yml` — the release: a `v*`
  tag push builds the archives and `checksums.txt` and attests their
  provenance. `scripts/check-release-artifacts.sh` asserts the result, both
  there and in build.yml's `release-dryrun` snapshot on every pull request.

Layer contracts are canonical in each package's head doc comment.

## Conventions

- **Verify with `sh scripts/check.sh`** (module hygiene / build / vet / gofmt /
  `test -race` / lint / docs guard / smoke). Green here ⇒ green CI. The smoke
  assertions live in `scripts/smoke.sh` and the README guard in
  `scripts/check-docs.sh`; `check.sh` and `build.yml` both call them, so add a
  check there, never to one caller.
- House style follows the go-dev skill: thin main + `internal/`, typed exit
  codes, stdlib-only tests (no testify, no `t.Parallel()`).
- **Exit codes** are constants in `internal/cli`, and `stile --help` prints
  them (the help text is built from the constants). Errors go to **stderr**
  only; stdout stays pure data.
- **Releases** are cut by pushing the tag `glyph bump --since-tag` prints;
  `release.yml` does the rest, and the release is public the moment the tag
  lands.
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
  The README names no release version and runs `stile` only with the commands
  and flags `stile --help` names; `scripts/check-docs.sh` holds both.
- **Third-party GitHub Actions are pinned to a commit SHA** with a `# vX`
  comment (Dependabot bumps them).

## Fleet-managed files (do not hand-edit here)

Any file whose header reads `Canonical standard file managed by fleet-sync` is
distributed by the org `.github` repo and overwritten on its next run — edit
the canonical copy there. The authoritative list is the `MANIFEST=` line in
`.github/.github/workflows/fleet-sync.yml`. `build.yml` and `govulncheck.yml`
carry no fleet header and are the repo-local, editable workflows.
