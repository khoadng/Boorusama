{
  pkgs,
  flutter,
  src,
  i18nCliSource,
  gitCommit ? "unknown",
  gitBranch ? "unknown",
  sourceDateEpoch ? 315532800,
}:

let
  inherit (pkgs) lib stdenv;

  versionLine =
    lib.findFirst (line: lib.hasPrefix "version:" line) (throw "version is missing from pubspec.yaml")
      (lib.splitString "\n" (builtins.readFile (src + "/pubspec.yaml")));
  version = lib.trim (lib.removePrefix "version:" versionLine);
  pubspecLock = lib.importJSON ./pubspec.lock.json;
  gitHashes = lib.importJSON ./git-hashes.json;

  i18nCli = (pkgs.buildDartApplication.override { dart = flutter; }) {
    pname = "boorusama-i18n";
    inherit version;
    src = i18nCliSource;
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
    copyDesktopItems
    clang
    cmake
    ninja
    meson
    nasm
    pkg-config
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

  env = {
    DART_SUPPRESS_ANALYTICS = "true";
    FLUTTER_SUPPRESS_ANALYTICS = "true";
  };

  # Mirrors the repo CLI's FOSS Linux build: codegen, then `flutter build`
  # with the FOSS entry point and build metadata.
  flutterBuildFlags = [
    "--target=lib/main_foss.dart"
    "--dart-define=GIT_COMMIT=${gitCommit}"
    "--dart-define=GIT_BRANCH=${gitBranch}"
    "--dart-define=IS_FOSS_BUILD=true"
    "--dart-define=RELEASE_CHANNEL=unknown"
  ];

  preBuild = ''
    packages="$PWD/.dart_tool/package_config.json"
    slang="$(packagePath slang)/bin/slang.dart"

    ${i18nCli}/bin/booru_i18n validate
    (
      cd packages/i18n
      dart --packages="$packages" "$slang"
      dart --packages="$packages" tools/generate_language.dart
    )
    (
      cd packages/booru_clients
      for script in generate_config generate_yaml_configs generate_registry; do
        dart --packages="$packages" "tools/$script.dart"
      done
    )

    flutterBuildFlags+=(
      "--dart-define=BUILD_TIMESTAMP=$(date -u -d @${toString sourceDateEpoch} +%Y-%m-%dT%H:%M:%S.000Z)"
    )
  '';

  # The default phase expands the structured flutterBuildFlags array as a
  # scalar, which would drop every flag after the first.
  buildPhase = ''
    runHook preBuild
    mkdir -p build/flutter_assets/fonts
    flutter build linux -v --split-debug-info="$debug" "''${flutterBuildFlags[@]}"
    runHook postBuild
  '';

  postInstall = ''
    install -Dm644 assets/icon/icon-512x512.png \
      "$out/share/icons/hicolor/512x512/apps/com.degenk.boorusama.png"
  '';

  meta = {
    description = "Booru client for desktop and mobile";
    homepage = "https://github.com/khoadng/Boorusama";
    license = lib.licenses.gpl3Only;
    mainProgram = "boorusama";
    platforms = lib.platforms.linux;
  };
}
