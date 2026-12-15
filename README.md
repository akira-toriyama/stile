# stile

**An MCP server for furrow.** A Claude project chat has no shell, so it cannot
run the [furrow](https://github.com/akira-toriyama/furrow) CLI. stile runs beside
a board checkout, calls `furrow` for it, and returns the JSON through a custom
connector. The contract that stile never imports furrow's Go packages, and why,
is in [CLAUDE.md](CLAUDE.md).

A stile is the step over a field fence: people cross, and the fence stays
closed.

## Status

A skeleton. The binary reports its build identity and nothing else; there is no
MCP endpoint yet.

```sh
go build -o bin/stile ./cmd/stile
bin/stile version          # one line
bin/stile version --json   # {"version": ..., "commit": ..., "date": ..., "go": ...}
```

Exit codes: `0` ok, `2` usage or validation, `3` internal or I/O. Errors go to
stderr only; stdout stays pure payload.

## The plan

Decided, not built. Nothing below is measured yet; the first task is a
connection proof.

- **Reads first.** The goal is that a project chat reads a furrow board. Write
  tools follow once reads work.
- **A client of the furrow CLI.** stile runs `furrow` with a fixed argument
  vector, never through a shell, and exposes only the subcommands on its allow
  list. It calls `furrow sync` before a read and passes furrow's error `kind`
  through unchanged.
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
sh scripts/check.sh                      # the local mirror of CI
git config core.hooksPath scripts/hooks  # once per clone: lint commit messages
```

Commits follow the fleet convention; `glyph.toml` is the grammar
([CONTRIBUTING](https://github.com/akira-toriyama/.github/blob/main/CONTRIBUTING.md)).

## License

[MIT](LICENSE)
