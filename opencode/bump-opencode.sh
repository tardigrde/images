#!/usr/bin/env bash
# Bump the opencode version in opencode/Dockerfile together with both SHA-256
# values (arm64 and amd64). Renovate changes OPENCODE_VERSION only; the build
# then fails on the checksum. Run this on the Renovate branch to fix it:
#
#   opencode/bump-opencode.sh 2.5.1     # a given version
#   opencode/bump-opencode.sh           # the version now in the Dockerfile
#
# Without an argument the script only checks the SHA-256 values and fixes
# them when they differ.
set -euo pipefail

dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dockerfile="$dir/Dockerfile"

version="${1:-$(sed -n 's/^ARG OPENCODE_VERSION=//p' "$dockerfile")}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad version: $version" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# Docker arch name -> name in the release file.
for pair in arm64:arm64 amd64:x64; do
  arch="${pair%%:*}"
  asset="${pair##*:}"
  url="https://github.com/anomalyco/opencode/releases/download/v${version}/opencode-linux-${asset}.tar.gz"
  curl -fsSLo "$tmp/$arch.tgz" "$url"
  sum="$(sha256sum "$tmp/$arch.tgz" | cut -d' ' -f1)"
  sed -i "s/^ARG OPENCODE_SHA256_${arch}=.*/ARG OPENCODE_SHA256_${arch}=$sum/" "$dockerfile"
  echo "$arch $sum"
done

sed -i "s/^ARG OPENCODE_VERSION=.*/ARG OPENCODE_VERSION=$version/" "$dockerfile"
echo "OPENCODE_VERSION=$version"
