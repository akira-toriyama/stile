# CLAUDE.md — stile

stile は MCP server（Go）で、Claude の project の chat が、custom connector を通して furrow board に届くように
する。今できることと計画していることは、[README.md](README.md) にある。

## この repo の立ち位置（最初に読む）

- **stile は furrow の CLI/JSON の client である**。furrow の Go package を **import しない**。これは
  [furrow の non-goals](https://github.com/akira-toriyama/furrow/blob/main/docs/non-goals.md) に書かれた取り決めで
  ある。TUI の兄弟の [ridge](https://github.com/akira-toriyama/ridge) も同じ契約に従う。
- **ロジックの置き場所は furrow の 1 か所だけ**。stile は、board の規則も、query の文法も、merge のロジックも
  足さない。furrow が出力しないものを tool が必要とするときは、furrow に PR を送る。
- **task は furrow board に置く**。場所は
  [akira-toriyama/projects](https://github.com/akira-toriyama/projects)。GitHub の issue は使わない。

## 配置（依存の規則: cmd → cli → version。version は repo の中のものを何も import しない）

- `cmd/stile/main.go` — 薄い入り口。`os.Exit(cli.Execute())` だけ。
- `internal/cli` — コマンドラインの adapter: 引数、stream、exit code の契約。解析は標準ライブラリの `flag` が
  する。CLI の framework は無い。
- `internal/version` — build の identity（ldflags で注入、VCS に fallback）。
- `build.sh` — checkout から `bin/stile` への build。version は git から刻む。`install.sh` は無い。常駐する server
  は GitHub の release から入れる。
- `flake.nix` — source からの `nix run`（`dev` と報告する）と dev shell。module に依存が無い間は、`vendorHash` は
  `null` である。
- `.goreleaser.yaml` + `.github/workflows/release.yml` — release。`v*` の tag の push が、archive と
  `checksums.txt` を build し、その provenance を attest する。その結果は `scripts/check-release-artifacts.sh` が
  検査する。この検査は、release.yml と、すべての pull request で動く build.yml の `release-dryrun` の snapshot の
  両方にある。

層の契約の正本は、各 package の先頭の doc comment。

## 慣習

- **`sh scripts/check.sh` で検証する**（module hygiene / build / vet / gofmt / `test -race` / lint / docs guard /
  smoke）。ここが緑 ⇒ CI も緑。smoke の assertion は `scripts/smoke.sh` に、README の guard は
  `scripts/check-docs.sh` にある。`check.sh` と `build.yml` は両方ともこの 2 つを呼ぶので、検査はそこに足し、
  片方の呼び出し側には決して足さない。
- 書き方は go-dev skill に従う: 薄い main + `internal/`、型付きの exit code、stdlib だけのテスト（testify なし、
  `t.Parallel()` なし）。
- **exit code** は `internal/cli` の定数で、`stile --help` が出力する（help の文は定数から組み立てる）。エラーは
  **stderr** だけに出す。stdout は純粋なデータに保つ。
- **release** は、`glyph bump --since-tag` が出力する tag を push して切る。残りは `release.yml` がする。tag が
  着いた瞬間に、release は公開される。
- **新しい依存には、pull request に理由が要る**。今の module には 1 つも無い。
- **commit:** gitmoji で書く。形式を暗唱せず、
  [CONTRIBUTING](https://github.com/akira-toriyama/.github/blob/main/CONTRIBUTING.md) → `glyph.toml` を開く。push の
  前に `glyph lint --range origin/main..HEAD` を実行する。commit-msg hook（`git config core.hooksPath scripts/hooks`）は
  `glyph lint --stdin` を実行し、`glyph` が PATH に無いときは、note を出して skip する。
- **docs:** 英語だけで、コードを先にする。fleet の
  [doc-consistency policy](https://github.com/akira-toriyama/.github/blob/main/docs/doc-consistency-policy.md) に従う
  （翻訳を保存しない。事実はコードと CLI にあり、docs はそれを指す）。README は release の version を書かず、`stile` を
  実行する例には `stile --help` が挙げるコマンドと flag だけを使う。両方を `scripts/check-docs.sh` が守らせる。
- **第三者の GitHub Actions は commit SHA に pin する**。`# vX` のコメントを付ける（Dependabot が上げる）。

## fleet が管理するファイル（ここで手で編集しない）

header に `Canonical standard file managed by fleet-sync` とあるファイルは、org の `.github` repo が配り、次の実行で
上書きされる。そこにある正本を編集する。正式な一覧は、`.github/.github/workflows/fleet-sync.yml` の `MANIFEST=` の行で
ある。`build.yml` と `govulncheck.yml` は fleet の header を持たない。この repo だけの、編集してよい workflow である。
