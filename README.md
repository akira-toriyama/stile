# stile

> An MCP server that lets a Claude project chat read a furrow board through a custom connector.

**stile** wraps the [furrow](https://github.com/akira-toriyama/furrow) CLI for
a Claude project chat. A project chat has no shell, so it cannot run `furrow`.
stile runs beside a board checkout, calls `furrow` for it, and returns the JSON
through a custom connector. The contract that stile never imports furrow's Go
packages, and why, is in [CLAUDE.md](CLAUDE.md).

A stile is the step over a field fence: people cross, and the fence stays
closed.

**Status: a skeleton.** The binary reports its build identity and nothing
else; there is no MCP endpoint yet.

## Install

Every [release](https://github.com/akira-toriyama/stile/releases) carries
archives for Linux and macOS (amd64 and arm64), `checksums.txt`, and a build
provenance attestation that ties each archive to the workflow run that built
it. stile runs as a resident server installed from one of those archives,
pinned by version and hash, so there is no Homebrew cask and no install script.

```sh
# one release's archive for this machine, and its checksums
gh release download <tag> --repo akira-toriyama/stile \
  --pattern 'stile_*_darwin_arm64.tar.gz' --pattern checksums.txt

# the hash, then the provenance: built by this repository's release workflow
shasum -a 256 --ignore-missing -c checksums.txt
gh attestation verify stile_*_darwin_arm64.tar.gz --repo akira-toriyama/stile

tar -xzf stile_*_darwin_arm64.tar.gz stile
./stile version
```

## Quickstart

```sh
sh build.sh                 # bin/stile, with the version stamped from git
bin/stile version           # the build identity on one line
bin/stile version --json    # the same, as one JSON object
bin/stile --help            # the contract: commands, flags, exit codes
```

**The contract is `stile --help`**, printed by the binary rather than kept
here: every command and flag, the exit codes, and what goes to stdout and to
stderr.

## How it works

Decided, not built. A throwaway prototype proved the route end to end
(claude.ai → Cloudflare Access → Cloudflare Tunnel → a loopback server); stile
itself implements none of it yet.

- **The tools are furrow's.** stile keeps no tool table. `tools/list` answers
  with what `furrow mcp tools` prints, and `tools/call` hands the tool name and
  its JSON arguments to `furrow mcp call`, which runs one furrow command. A
  tool's name, description and arguments come from the furrow binary that runs
  it, so they cannot drift from what it does. Those two furrow commands are
  planned, not released.
- **A client of the furrow CLI.** stile runs `furrow` with a fixed argument
  vector, never through a shell, brings the board checkout up to date before a
  read, and passes furrow's error `kind` through unchanged.
- **Reads first.** The goal is that a project chat reads a furrow board. Until
  write tools open, stile lists and runs only the tools furrow marks
  read-only.
- **Loopback only.** stile listens on `127.0.0.1`. A Cloudflare Tunnel on a
  domain of its own carries the requests in, and Cloudflare Access signs the
  caller in with OAuth before a request reaches the machine. stile verifies the
  Access token on every request.
- **No MCP SDK.** The server exposes tools only and keeps no session, so the
  protocol surface is small enough for the standard library.

Tasks and their findings are on the furrow board in
[akira-toriyama/projects](https://github.com/akira-toriyama/projects), which is
private.

## Development

```sh
sh scripts/check.sh                      # build / vet / test -race / lint / docs guard / smoke
git config core.hooksPath scripts/hooks  # once per clone: commit-msg runs `glyph lint --stdin`
glyph lint --range origin/main..HEAD     # before pushing: the check CI runs
nix develop                              # optional: go, golangci-lint, govulncheck, goreleaser
```

Commits follow the fleet [commit convention](https://github.com/akira-toriyama/.github/blob/main/CONTRIBUTING.md);
this repository's `glyph.toml` is its machine-readable form.

## License

[MIT](LICENSE)
