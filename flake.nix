{
  description = "Boorusama Linux package, overlay and development shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      fs = nixpkgs.lib.fileset;
      # Only what the Linux build reads, so unrelated edits keep the cache.
      appSource = fs.toSource {
        root = ./.;
        fileset = fs.unions [
          ./lib
          ./packages
          ./assets
          ./linux
          ./pubspec.yaml
          ./pubspec.lock
          ./pubspec_overrides.yaml
          ./CHANGELOG.md
          ./analysis_options.yaml
          ./all_lint_rules.yaml
          ./.metadata
        ];
      };
      i18nCliSource = fs.toSource {
        root = ./dev/i18n_cli;
        fileset = ./dev/i18n_cli;
      };
      fvmConfig = builtins.fromJSON (builtins.readFile ./.fvmrc);
      expectedFlutterVersion = fvmConfig.flutter;
      flutterSeries =
        version:
        nixpkgs.lib.concatStringsSep "." (nixpkgs.lib.take 2 (nixpkgs.lib.splitString "." version));
      expectedFlutterSeries = flutterSeries expectedFlutterVersion;
      supportsFlutter =
        flutter:
        flutterSeries flutter.version == expectedFlutterSeries && !nixpkgs.lib.hasInfix "-" flutter.version;
      unsupportedFlutterMessage =
        flutter:
        "Boorusama source builds require a stable Flutter ${expectedFlutterSeries}.x; nixpkgs provides ${flutter.version}";
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            flutter =
              assert nixpkgs.lib.assertMsg (supportsFlutter pkgs.flutterPackages.v3_50) (
                unsupportedFlutterMessage pkgs.flutterPackages.v3_50
              );
              pkgs.flutterPackages.v3_50;
          in
          f { inherit system pkgs flutter; }
        );
    in
    {
      # Builds with this flake's pinned nixpkgs, which provides the Flutter
      # release the app requires.
      overlays.default = final: _prev: {
        boorusama = self.packages.${final.stdenv.hostPlatform.system}.boorusama;
      };

      packages = forAllSystems (
        { pkgs, flutter, ... }:
        let
          boorusama = import ./nix/package.nix {
            inherit pkgs flutter i18nCliSource;
            src = appSource;
            gitCommit = self.rev or self.dirtyRev or "unknown";
            gitBranch = "nix";
            sourceDateEpoch = self.lastModified or 315532800;
          };
        in
        {
          inherit boorusama;
          default = boorusama;
        }
      );

      devShells = forAllSystems (
        { pkgs, flutter, ... }:
        {
          default = import ./nix/dev-shell.nix {
            inherit pkgs flutter expectedFlutterVersion;
          };
        }
      );

      checks = forAllSystems (
        { system, pkgs, ... }:
        {
          boorusama = self.packages.${system}.boorusama;
          # Fails when a pubspec.lock changed without running nix/update-deps.sh.
          lockfiles =
            pkgs.runCommand "boorusama-nix-lockfiles"
              {
                nativeBuildInputs = [
                  pkgs.yq
                  pkgs.jq
                ];
              }
              ''
                same() {
                  if ! diff <(yq -S . "$1") <(jq -S . "$2") >/dev/null; then
                    echo "$2 is stale; run nix/update-deps.sh" >&2
                    exit 1
                  fi
                }
                same ${./pubspec.lock} ${./nix/pubspec.lock.json}
                same ${./dev/i18n_cli/pubspec.lock} ${./nix/i18n-cli-pubspec.lock.json}
                touch "$out"
              '';
        }
      );

      formatter = forAllSystems ({ pkgs, ... }: pkgs.nixfmt-tree);
    };
}
