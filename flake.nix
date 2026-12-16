{
  # stile — `nix run github:akira-toriyama/stile` or `nix develop`.
  #
  # The resident server is installed from a GitHub release, pinned by version
  # and hash; this flake is the source-built channel and the dev shell. version
  # stays "dev" on purpose — a source build has no release number, so there is
  # nothing to go stale (the commit is stamped from the flake's own git rev).
  #
  # stile has no module dependencies, so there is no go.sum and nothing to
  # vendor: vendorHash is null. When a dependency arrives, set it to
  # pkgs.lib.fakeHash, run `nix build`, and paste the hash nix prints; fleet-sync
  # then ships scripts/repin-vendorhash.sh (it ships to a repo with both a
  # flake.nix and a go.sum), and the hub go-ci checks the stamp.
  description = "MCP server that lets a Claude project chat read a furrow board";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        version = "dev";
        rev = self.rev or self.dirtyRev or "unknown";
        v = "github.com/akira-toriyama/stile/internal/version";
      in
      {
        packages.default = pkgs.buildGoModule {
          pname = "stile";
          inherit version;
          src = ./.;
          vendorHash = null;
          ldflags = [
            "-s" "-w"
            "-X ${v}.Version=${version}"
            "-X ${v}.Commit=${rev}"
          ];
          subPackages = [ "cmd/stile" ];
          meta = with pkgs.lib; {
            description = "MCP server that lets a Claude project chat read a furrow board";
            homepage = "https://github.com/akira-toriyama/stile";
            license = licenses.mit;
            mainProgram = "stile";
          };
        };

        apps.default = flake-utils.lib.mkApp {
          drv = self.packages.${system}.default;
          name = "stile";
        };

        devShells.default = pkgs.mkShell {
          # pkgs.go, not a pinned go_1_xx: nixpkgs removes EOL versions. With
          # GOTOOLCHAIN at its default (auto), go switches up to go.mod's
          # `toolchain` (the one CI builds with) only when that is newer; a
          # newer nixpkgs go builds as itself. scripts/check.sh is the mirror
          # of CI either way.
          packages = [ pkgs.go pkgs.golangci-lint pkgs.govulncheck pkgs.goreleaser ];
        };
      });
}
