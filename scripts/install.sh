#!/usr/bin/env bash
# tob installer: downloads the latest release asset for this Mac and installs
# it to ~/.local/bin, verifying the published SHA-256 checksum before install.
# Release assets are built for arm64 (Apple Silicon) only; x86_64 users should
# build from source (`swift build -c release`).
set -euo pipefail

repo="${TOB_REPO:-CorvidLabs/tob}"
dest="${TOB_INSTALL_DIR:-$HOME/.local/bin}"

if [ "$(uname -m)" != "arm64" ]; then
  echo "tob release assets are built for Apple Silicon (arm64) only." >&2
  echo "On Intel, build from source: git clone https://github.com/${repo}.git && cd tob && swift build -c release" >&2
  exit 1
fi

triple="aarch64-apple-darwin"
asset="tob-${triple}.tar.gz"
base="https://github.com/${repo}/releases/latest/download"

echo "Downloading ${base}/${asset}"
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
