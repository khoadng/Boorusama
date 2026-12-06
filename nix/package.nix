{
  pkgs,
  flutter,
  src,
  gitCommit ? "unknown",
  gitBranch ? "unknown",
}:

let
  inherit (pkgs) lib stdenv;

  workspaceDart = pkgs.writeShellScriptBin "boorusama-dart" ''
    if [[ "$PWD" != */dev/boorusama_cli && "''${1:-}" == run ]]; then
      package_config_root="$PWD"
      if [[ "''${2:-}" == *.dart ]]; then
        package_config_root="$(${pkgs.coreutils}/bin/dirname \
          "$(${pkgs.coreutils}/bin/realpath -m "$2")")"
      fi
      while [[ "$package_config_root" != / && ! -f "$package_config_root/.dart_tool/package_config.json" ]]; do
        package_config_root="$(${pkgs.coreutils}/bin/dirname "$package_config_root")"
      done
      package_config="$package_config_root/.dart_tool/package_config.json"

      if [[ "''${2:-}" == *.dart ]]; then
        shift
        exec ${flutter}/bin/dart \
          --packages="$package_config" "$@"
      fi

      target="''${2:-}"
      package="''${target%%:*}"
      executable="''${target#*:}"
      if [[ "$executable" == "$target" ]]; then
        executable="$package"
      fi
      package_root="$(${pkgs.jq}/bin/jq -r --arg name "$package" \
        '.packages[] | select(.name == $name) | .rootUri' "$package_config")"
      if [[ "$package_root" == file://* ]]; then
        package_root="''${package_root#file://}"
      else
        package_root="$(${pkgs.coreutils}/bin/realpath -m \
          "$package_config_root/.dart_tool/$package_root")"
      fi
      shift 2
      exec ${flutter}/bin/dart --packages="$package_config" \
        "$package_root/bin/$executable.dart" "$@"
    fi
    exec ${flutter}/bin/dart "$@"
  '';

  versionLine =
    lib.findFirst (line: lib.hasPrefix "version:" line) (throw "version is missing from pubspec.yaml")
      (lib.splitString "\n" (builtins.readFile (src + "/pubspec.yaml")));
  version = lib.trim (lib.removePrefix "version:" versionLine);
  pubspecLock = lib.importJSON ./pubspec.lock.json;
  gitHashes = lib.importJSON ./git-hashes.json;

  cli = (pkgs.buildDartApplication.override { dart = flutter; }) {
    pname = "boorusama-cli";
    inherit version;
    src = src + "/dev/boorusama_cli";
    pubspecLock = lib.importJSON ./cli-pubspec.lock.json;
    dartEntryPoints = {
      "bin/boorusama" = "bin/boorusama.dart";
    };
  };

  i18nCli = (pkgs.buildDartApplication.override { dart = flutter; }) {
    pname = "boorusama-i18n";
    inherit version;
    src = src + "/dev/i18n_cli";
    pubspecLock = lib.importJSON ./i18n-cli-pubspec.lock.json;
    dartEntryPoints = {
      "bin/booru_i18n" = "bin/booru_i18n.dart";
    };
  };

  mdkSdk = pkgs.fetchurl {
    url =
      if stdenv.hostPlatform.isAarch64 then
        "https://github.com/wang-bin/mdk-sdk/releases/download/v0.38.0/mdk-sdk-linux.tar.xz"
      else
        "https://github.com/wang-bin/mdk-sdk/releases/download/v0.38.0/mdk-sdk-linux-x64.tar.xz";
    hash =
      if stdenv.hostPlatform.isAarch64 then
        "sha256-DOXMAqKtsHvQ0EPSy4i72XZpKC+EhiTqPdENU3dXr/c="
      else
        "sha256-nOKbHCmqLQUeUvUK+KFXirgPbReVWik1UU4cabiiPT4=";
  };

  copyPatchedSource =
    {
      pname,
      version,
      src,
      postPatch ? "",
    }:
    stdenv.mkDerivation {
      inherit
        pname
        version
        src
        postPatch
        ;
      inherit (src) passthru;
      dontConfigure = true;
      dontBuild = true;
      installPhase = ''
        runHook preInstall
        mkdir -p "$out"
        cp -R . "$out"
        runHook postInstall
      '';
    };

  desktopItem = pkgs.makeDesktopItem {
    name = "com.degenk.boorusama";
    desktopName = "Boorusama";
    comment = "Browse and manage images from booru sites";
    exec = "boorusama";
    icon = "com.degenk.boorusama";
    categories = [ "Graphics" ];
    terminal = false;
  };
in
flutter.buildFlutterApplication {
  pname = "boorusama";
  inherit version src;

  inherit pubspecLock;
  inherit gitHashes;

  customSourceBuilders = {
    fvp =
      { version, src, ... }:
      copyPatchedSource {
        pname = "fvp";
        inherit version src;
        postPatch = ''
          sed -i '/file(WRITE.*VERSION_HEADER_FILE/d' cmake/deps.cmake
          mkdir -p linux/mdk-sdk
          tar -xJf ${mdkSdk} -C linux
          test -f linux/mdk-sdk/lib/cmake/FindMDK.cmake
        '';
      };

    # Nixpkgs' builder only knows SQLCipher hashes for specific sqlite3
    # releases. The app never uses SQLCipher, so link against system SQLite.
    sqlite3 =
      { version, src, ... }:
      stdenv.mkDerivation {
        pname = "sqlite3";
        inherit version src;
        inherit (src) passthru;
        setupHook = pkgs.writeScript "sqlite3-setup-hook" ''
          sqliteFixupHook() {
            runtimeDependencies+=('${lib.getLib pkgs.sqlite}')
          }

          preFixupHooks+=(sqliteFixupHook)
        '';
        postPatch = ''
          substituteInPlace lib/src/hook/compile/description.dart \
            --replace-fail "return fromGitHub(LibraryType.sqlite3);" "return LookupSystem('sqlite3');"
        '';
        dontConfigure = true;
        dontBuild = true;
        installPhase = ''
          runHook preInstall
          cp --recursive . "$out"
          runHook postInstall
        '';
      };
  };

  nativeBuildInputs = with pkgs; [
    autoPatchelfHook
    cli
    copyDesktopItems
    git
    clang
    cmake
    ninja
    meson
    nasm
    pkg-config
    gnumake
    gnutar
    which
    zip
  ];

  buildInputs = with pkgs; [
    gtk3
    libepoxy
    libGL
    libass
    libplacebo
    libunwind
    shaderc
    vulkan-loader
    lcms2
    libdovi
    ffmpeg
    mpv
    libdvdnav
    libdvdread
    libdvdcss
    mujs
    wayland
    libarchive
    libbluray
    lua5_1
    rubberband
    libuchardet
    libxfixes
    libx11
    zimg
    zlib
    alsa-lib
    openal
    pipewire
    libpulseaudio
    libcaca
    libdrm
    libdisplay-info
    mesa
    libgbm
    wayland-protocols
    libxkbcommon
    libxscrnsaver
    libxext
    libxpresent
    libxrandr
    nv-codec-headers-12
    libva
    libvdpau
    lz4
    xz
  ];

  # MDK ships an optional Rockchip hardware-decoder backend. Nixpkgs' own MDK
  # package ignores this library too because rockchip-mpp is not packaged.
  autoPatchelfIgnoreMissingDeps = [ "librockchip_mpp.so.1" ];

  desktopItems = [ desktopItem ];

  postPatch = ''
    # Nixpkgs' Dart workspace hook treats workspace entries as literal paths,
    # so expand pub's glob entries before dependencies are configured.
    sed -n '/^workspace:/,/^[^ ]/s/^  - //p' pubspec.yaml | while read -r pattern; do
      for dir in $pattern; do
        if [[ -f "$dir/pubspec.yaml" ]]; then
          printf '  - %s\n' "$dir"
        fi
      done
    done > "$NIX_BUILD_TOP/workspace-members"
    test -s "$NIX_BUILD_TOP/workspace-members"
    sed -i '/^workspace:/,/^[^ ]/{/^  - /d}' pubspec.yaml
    sed -i "/^workspace:/r $NIX_BUILD_TOP/workspace-members" pubspec.yaml

    # Flutter 3.47's Linux engine does not fall back to system fonts when its
    # default Roboto family is unavailable. Bundle the family so text renders on
    # minimal NixOS installations and in VMs.
    mkdir -p assets/fonts
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-Regular.ttf assets/fonts/
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-Italic.ttf assets/fonts/
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-Medium.ttf assets/fonts/
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-MediumItalic.ttf assets/fonts/
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-Bold.ttf assets/fonts/
    cp ${pkgs.roboto}/share/fonts/truetype/Roboto-BoldItalic.ttf assets/fonts/
    substituteInPlace pubspec.yaml \
      --replace-fail \
        "  uses-material-design: true" \
        $'  uses-material-design: true\n  fonts:\n    - family: Roboto\n      fonts:\n        - asset: assets/fonts/Roboto-Regular.ttf\n        - asset: assets/fonts/Roboto-Italic.ttf\n          style: italic\n        - asset: assets/fonts/Roboto-Medium.ttf\n          weight: 500\n        - asset: assets/fonts/Roboto-MediumItalic.ttf\n          weight: 500\n          style: italic\n        - asset: assets/fonts/Roboto-Bold.ttf\n          weight: 700\n        - asset: assets/fonts/Roboto-BoldItalic.ttf\n          weight: 700\n          style: italic'

    # Flutter 3.47 on AArch64 can submit the first frame before bundled fonts
    # are registered. Since that frame is not invalidated afterward, text then
    # remains invisible for the process lifetime. Load the Nix-only font assets
    # before runApp so registration is deterministic.
    substituteInPlace lib/main_foss.dart \
      --replace-fail \
        "import 'package:kurumi/material.dart';" \
        $'import \'package:flutter/services.dart\';\nimport \'package:kurumi/material.dart\';' \
      --replace-fail \
        "void main() {" \
        "Future<void> main() async {" \
      --replace-fail \
        "  WidgetsFlutterBinding.ensureInitialized();" \
        $'  WidgetsFlutterBinding.ensureInitialized();\n\n  final roboto = FontLoader(\'Roboto\')\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-Regular.ttf\'))\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-Italic.ttf\'))\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-Medium.ttf\'))\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-MediumItalic.ttf\'))\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-Bold.ttf\'))\n    ..addFont(rootBundle.load(\'assets/fonts/Roboto-BoldItalic.ttf\'));\n  await roboto.load();'
  '';

  # CMake and Meson are needed by Flutter's Linux plugins, but the application
  # has no repository-root configure step. Keep the Dart/Flutter setup hooks so
  # Nix installs the generated, immutable package configuration.
  configurePhase = ''
    runHook preConfigure
    runHook postConfigure
  '';

  # The Dart builders use structured attrs, so only `env` reaches the builder.
  env = {
    BOORUSAMA_USE_FVM = "false";
    BOORUSAMA_FLUTTER = "${flutter}/bin/flutter";
    BOORUSAMA_DART = "${workspaceDart}/bin/boorusama-dart";
    BOORUSAMA_I18N = "${i18nCli}/bin/booru_i18n";
    BOORUSAMA_GIT_COMMIT = gitCommit;
    BOORUSAMA_GIT_BRANCH = gitBranch;
    DART_SUPPRESS_ANALYTICS = "true";
    FLUTTER_SUPPRESS_ANALYTICS = "true";
  };

  buildPhase = ''
    runHook preBuild

    export HOME="$NIX_BUILD_TOP/home"
    export XDG_CONFIG_HOME="$HOME/.config"
    export XDG_CACHE_HOME="$HOME/.cache"
    mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
    export BOORUSAMA_ROOT="$PWD"
    boorusama build linux \
      --foss \
      --release \
      --offline \
      --ci \
      --output-dir "$NIX_BUILD_TOP/boorusama-artifacts"

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    artifact="$(find "$NIX_BUILD_TOP/boorusama-artifacts" -maxdepth 1 -name '*-linux-*.tar.gz' -print -quit)"
    test -n "$artifact"

    # buildFlutterApplication always declares this output on Linux.
    mkdir -p "$debug" "$out/app/boorusama" "$out/bin"
    tar -xzf "$artifact" -C "$out/app/boorusama"
    ln -s "$out/app/boorusama/boorusama" "$out/bin/boorusama"

    install -Dm644 assets/icon/icon-512x512.png \
      "$out/share/icons/hicolor/512x512/apps/com.degenk.boorusama.png"

    runHook postInstall
  '';

  meta = {
    description = "Booru client for desktop and mobile";
    homepage = "https://github.com/khoadng/Boorusama";
    license = lib.licenses.gpl3Only;
    mainProgram = "boorusama";
    platforms = lib.platforms.linux;
  };
}
