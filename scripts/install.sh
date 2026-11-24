#!/usr/bin/env bash
# tob installer: downloads the latest release asset for this Mac and installs
# it to ~/.local/bin. Works without auth once the repo is public; until then
# use `gh release download` (authenticated) or build from source.
set -euo pipefail

repo="${TOB_REPO:-CorvidLabs/tob}"
dest="${TOB_INSTALL_DIR:-$HOME/.local/bin}"
arch="$(uname -m)"; [ "$arch" = "arm64" ] && triple="aarch64-apple-darwin" || triple="x86_64-apple-darwin"
asset="tob-${triple}.tar.gz"
url="https://github.com/${repo}/releases/latest/download/${asset}"

echo "Downloading ${url}"
mkdir -p "$dest" /tmp/tob-install
curl -fSL "$url" -o "/tmp/tob-install/${asset}"
tar -xzf "/tmp/tob-install/${asset}" -C /tmp/tob-install
install -m 755 "/tmp/tob-install/tob" "$dest/tob"
rm -rf /tmp/tob-install
echo "Installed $( "$dest/tob" --version ) to ${dest}/tob"
echo "Make sure ${dest} is on your PATH."
