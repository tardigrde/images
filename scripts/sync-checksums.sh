#!/usr/bin/env bash
# Set the SHA-256 ARGs of downloaded tools to match the version ARGs.
#
# Renovate changes only the version ARG (for example OPENCODE_VERSION). It cannot
# change the checksums, so the build fails on the checksum. Run this script on
# the Renovate branch and push the result. It fixes every tool in every
# Dockerfile.
#
#   scripts/sync-checksums.sh                  # fix all Dockerfiles
#   scripts/sync-checksums.sh --check          # only check, exit 1 if wrong
#   scripts/sync-checksums.sh opencode/Dockerfile   # only this file
#
# A tool is a pair of ARGs: <TOOL>_VERSION and <TOOL>_SHA256_<arch>
# (arch: arm64, amd64). To add a tool, add a case in release_url below.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

check=0
if [[ "${1:-}" == "--check" ]]; then check=1; shift; fi
files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then files=(*/Dockerfile); fi

# release_url TOOL VERSION ARCH -> download URL of the file the Dockerfile checks.
release_url() {
  local tool=$1 v=$2 arch=$3 x64=$3
  [[ $arch == amd64 ]] && x64=x64
  case $tool in
    OPENCODE) echo "https://github.com/anomalyco/opencode/releases/download/v${v}/opencode-linux-${x64}.tar.gz" ;;
    GH)       echo "https://github.com/cli/cli/releases/download/v${v}/gh_${v}_linux_${arch}.tar.gz" ;;
    MISE)     echo "https://github.com/jdx/mise/releases/download/v${v}/mise-v${v}-linux-${x64}" ;;
    *) echo "no download URL for tool $tool" >&2; return 1 ;;
  esac
}

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
bad=0

for f in "${files[@]}"; do
  while read -r tool; do
    version="$(sed -n "s/^ARG ${tool}_VERSION=//p" "$f")"
    for arch in arm64 amd64; do
      line="ARG ${tool}_SHA256_${arch}="
      old="$(sed -n "s/^${line}//p" "$f")"
      [[ -n $old ]] || continue
      curl -fsSLo "$tmp/dl" "$(release_url "$tool" "$version" "$arch")"
      new="$(sha256sum "$tmp/dl" | cut -d' ' -f1)"
      if [[ $new == "$old" ]]; then
        echo "ok      $f $tool $version $arch"
      elif (( check )); then
        echo "WRONG   $f $tool $version $arch"; bad=1
      else
        sed -i "s/^${line}.*/${line}$new/" "$f"
        echo "fixed   $f $tool $version $arch"
      fi
    done
  done < <(sed -n 's/^ARG \([A-Z0-9]*\)_SHA256_arm64=.*/\1/p' "$f")
done
exit $bad
