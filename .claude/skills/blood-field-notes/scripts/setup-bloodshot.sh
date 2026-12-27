#!/bin/bash
# Install Bloodshot (https://github.com/anomalyco/bloodshot) on Ubuntu 24.04 x86-64.
# Usage: setup-bloodshot.sh [LINK_DIR]     needs root for apt and /usr/local
# Bloodshot keeps its own Blood 0.0.23 in its checkout; the `blood` command is not touched.
set -euo pipefail

cli_ver=0.1.1
cli_sha=81e318b5fcd81b150e132d4a982801979933cabb27cb2b17d537fe5045decb1f
src_rev=1fa23e54d9e34ec03b793f152c03773f8529066e
wgpu_sha=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
ffmpeg_sha=e74164b65c9ea1487ace76af2c1ff7b3b1476bd4d62bd584b0fd986e0a8f3222
gh=https://github.com

link_dir="${1:-/usr/local/bin}"
src="${BLOODSHOT_DIR:-$HOME/anomalyco/bloodshot}"
opt="$HOME/.local/opt"

[ "$(uname -sm)" = "Linux x86_64" ] || { echo "setup-bloodshot.sh: Linux x86_64 only" >&2; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fetch() { # URL SHA256 FILE
  curl -fsSL --retry 3 -o "$3" "$1"
  echo "$2  $3" | sha256sum -c --quiet -
}

# The same packages as Bloodshot's CI, plus software Vulkan, glslc and fonts.
pkgs=(clang-20 zlib1g-dev rsync unzip curl xz-utils pkg-config
  libwayland-dev libxkbcommon-dev libx11-dev libxcb1-dev libxcb-randr0-dev libdbus-1-dev
  libfribidi-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libpng-dev libcairo2-dev
  libexif-dev libglu1-mesa-dev libicu-dev libmagickwand-6.q16-dev
  mesa-vulkan-drivers glslc fonts-noto-core fonts-dejavu-core fonts-liberation)
if ! dpkg -s "${pkgs[@]}" >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq || true # an unrelated blocked apt source must not stop the install
  apt-get install -y -qq --no-install-recommends "${pkgs[@]}" >/dev/null
fi

if [ ! -f "$opt/wgpu-29/lib/libwgpu_native.a" ]; then
  fetch "$gh/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip" "$wgpu_sha" "$tmp/wgpu.zip"
  mkdir -p "$opt/wgpu-29"
  unzip -qo "$tmp/wgpu.zip" -d "$opt/wgpu-29"
fi

# Ubuntu's FFmpeg 6 is too old. Blood only looks for C headers in system directories.
if [ ! -x "$opt/ffmpeg-8.1/bin/ffmpeg" ] || [ ! -f /usr/local/include/libavcodec/avcodec.h ]; then
  fetch "$gh/FFmpeg-Builds/FFmpeg-Builds/releases/download/autobuild-2026-11-30-12-45/ffmpeg-n8.1.3-1018-g945159fc5b-linux64-gpl-shared-8.1.tar.xz" "$ffmpeg_sha" "$tmp/ffmpeg.tar.xz"
  mkdir -p "$opt/ffmpeg-8.1"
  tar -xJf "$tmp/ffmpeg.tar.xz" -C "$opt/ffmpeg-8.1" --strip-components=1
  cp -a "$opt/ffmpeg-8.1/include/." /usr/local/include/
  cp -a "$opt/ffmpeg-8.1"/lib/lib*.so* /usr/local/lib/
  ldconfig
fi

# An existing checkout is left at whatever revision it has.
if [ ! -d "$src/.git" ]; then
  git init -q "$src"
  git -C "$src" remote add origin "$gh/anomalyco/bloodshot"
  GIT_LFS_SKIP_SMUDGE=1 git -C "$src" fetch -q --depth 1 origin "$src_rev"
  GIT_LFS_SKIP_SMUDGE=1 git -C "$src" checkout -q --detach FETCH_HEAD
fi
BLOOD_CC=clang-20 "$src/scripts/bloodshot" setup

if [ "$("$link_dir/bloodshot" --version 2>/dev/null || true)" != "bloodshot $cli_ver" ]; then
  fetch "$gh/anomalyco/bloodshot/releases/download/v$cli_ver/bloodshot-$cli_ver-linux-x64.tar.gz" "$cli_sha" "$tmp/cli.tar.gz"
  tar -xzf "$tmp/cli.tar.gz" -C "$tmp" bloodshot
  install -m755 "$tmp/bloodshot" "$link_dir/bloodshot"
fi

"$link_dir/bloodshot" --version
echo "Source: $src"
echo "Before building films: export BLOOD_CC=clang-20 PATH=\"$opt/ffmpeg-8.1/bin:\$PATH\""
