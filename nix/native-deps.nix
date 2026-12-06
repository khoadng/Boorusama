# Native libraries shared by the package build and the dev shell.
{ pkgs }:

with pkgs;
[
  gtk3
  libepoxy
  libGL
  # media_kit links libmpv; its pkg-config file also requires every
  # Requires.private dependency, so take them from mpv itself.
  mpv-unwrapped

  # Prebuilt MDK and FFmpeg libraries bundled by fvp.
  alsa-lib
  fontconfig
  freetype
  fribidi
  harfbuzz
  libdrm
  libgbm
  libpulseaudio
  libx11
  libxcb
  lz4
  wayland
  xz
  zlib
]
++ mpv-unwrapped.buildInputs
