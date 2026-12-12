#!/usr/bin/env bash
# tob installer: downloads the latest Apple Silicon release and installs
# it to ~/.local/bin, verifying the published SHA-256 checksum before install.
# Release assets are macOS arm64 only. Package.swift declares macOS 15.
set -euo pipefail

repo="${TOB_REPO:-CorvidLabs/tob}"
dest="${TOB_INSTALL_DIR:-$HOME/.local/bin}"

if [ "$(uname -s)" != "Darwin" ] || [ "$(uname -m)" != "arm64" ]; then
  echo "tob release assets are built for Apple Silicon macOS only." >&2
  echo "Package.swift requires macOS 15. Build there with: git clone https://github.com/${repo}.git && cd tob && swift build -c release" >&2
  exit 1
fi

triple="aarch64-apple-darwin"
asset="tob-${triple}.tar.gz"
base="https://github.com/${repo}/releases/latest/download"

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

echo "Downloading ${base}/${asset}"
mkdir -p "$dest"
curl -fSL "$base/${asset}" -o "$tmpdir/${asset}"
curl -fSL "$base/${asset}.sha256" -o "$tmpdir/${asset}.sha256"

cd "$tmpdir"
echo "${asset}.sha256 content: $(cat "${asset}.sha256")"
echo "  actual sha256  : $(shasum -a 256 "${asset}" | awk '{print $1}')"
shasum -a 256 -c "${asset}.sha256"

tar -xzf "${asset}"
install -m 755 tob "$dest/tob"
cd /
echo "Installed $( "$dest/tob" --version ) to ${dest}/tob"
echo "Make sure ${dest} is on your PATH."
