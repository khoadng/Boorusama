{
  pkgs,
  flutter,
  expectedFlutterVersion,
}:

let
  boorusamaCli = pkgs.writeShellScriptBin "boorusama" ''
    root="''${BOORUSAMA_ROOT:-}"
    if [[ -z "$root" ]]; then
      root="$(${pkgs.git}/bin/git rev-parse --show-toplevel 2>/dev/null || pwd)"
    fi

    cli_dir="$root/dev/boorusama_cli"
    if [[ ! -f "$cli_dir/pubspec.yaml" ]]; then
      echo "boorusama: run this command from the Boorusama repository" >&2
      exit 1
    fi
    if [[ ! -f "$cli_dir/.dart_tool/package_config.json" ]]; then
      echo "boorusama: CLI dependencies are missing; run ./init.sh first" >&2
      exit 1
    fi

    cd "$cli_dir"
    exec env BOORUSAMA_ROOT="$root" ${flutter}/bin/dart \
      run boorusama_cli:boorusama "$@"
  '';

  # Loaded with dlopen at runtime, so the linker never records them.
  runtimeLibraries = with pkgs; [
    libGL
    libepoxy
    sqlite
    vulkan-loader
  ];
in
pkgs.mkShell {
  packages =
    (with pkgs; [
      flutter
      git
      boorusamaCli

      clang
      cmake
      ninja
      meson
      nasm
      pkg-config

      jq
      yq
      nix-prefetch-git
    ])
    ++ import ./native-deps.nix { inherit pkgs; };

  BOORUSAMA_USE_FVM = "false";
  # Lets plain `dart run` resolve Flutter-SDK dependencies during codegen.
  FLUTTER_ROOT = "${flutter}";
  DART_SUPPRESS_ANALYTICS = "true";
  FLUTTER_SUPPRESS_ANALYTICS = "true";

  shellHook = ''
    export BOORUSAMA_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
    export PUB_CACHE="$BOORUSAMA_ROOT/.dart_tool/nix-pub-cache"
    export XDG_CACHE_HOME="$BOORUSAMA_ROOT/.dart_tool/nix-cache"
    mkdir -p "$PUB_CACHE" "$XDG_CACHE_HOME"
    export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath runtimeLibraries}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

    if [ ${pkgs.lib.escapeShellArg flutter.version} != ${pkgs.lib.escapeShellArg expectedFlutterVersion} ]; then
      echo "warning: using Flutter ${flutter.version} for a source build; the official release toolchain is ${expectedFlutterVersion}" >&2
      echo "warning: patch differences are supported for source builds; official FVM builds remain exact" >&2
    fi
  '';
}
