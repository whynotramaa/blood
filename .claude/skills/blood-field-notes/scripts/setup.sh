#!/bin/sh
set -eu
ver="${BLOOD_VERSION:-0.0.19}"
link_dir="${1:-}"
bin="$HOME/.blood/bin/blood"
if [ ! -x "$bin" ] || ! "$bin" --version | grep -q "^blood $ver "; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "https://raw.githubusercontent.com/anomalyco/blood/v$ver/tools/install/install.sh" -o "$tmp/install.sh"
  sh "$tmp/install.sh" --version "$ver"
fi
if [ -n "$link_dir" ]; then ln -sfn "$bin" "$link_dir/blood"; fi
"$bin" --version
