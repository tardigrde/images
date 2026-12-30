#!/usr/bin/env bash
# Print which images the workflow must build, as "matrix=" and "images=" lines
# for GITHUB_OUTPUT.
#
#   scripts/plan-builds.sh pr      # compare with the first parent (the PR base)
#   scripts/plan-builds.sh main    # compare with the commit of the published image
#   scripts/plan-builds.sh all
#
# "main" reads the revision label of <image>:latest. So a failed or cancelled run
# loses nothing: the next run still sees the change. When the label cannot be
# read, the image is built.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
mode=${1:?usage: plan-builds.sh pr|main|all}
owner=${GITHUB_REPOSITORY_OWNER:-tardigrde}

# key dir image
images=(
  "opencode-server opencode opencode-image"
  "ci ci ci-image"
)

published_revision() {
  docker buildx imagetools inspect "ghcr.io/$owner/$1:latest" --format '{{json .Image}}' 2>/dev/null |
    jq -r '[.[].config.Labels["org.opencontainers.image.revision"]] | unique | if length == 1 then .[0] // "" else "" end'
}

changed=()
for entry in "${images[@]}"; do
  read -r key dir image <<<"$entry"
  case $mode in
    pr) since=HEAD^1 ;;
    main) since=$(published_revision "$image") || since="" ;;
    all) since="" ;;
    *) echo "unknown mode: $mode" >&2; exit 2 ;;
  esac
  if [[ -z $since ]] || ! git cat-file -e "$since^{commit}" 2>/dev/null ||
    ! git diff --quiet "$since" HEAD -- "$dir" .github/workflows/build.yml scripts/plan-builds.sh; then
    changed+=("$key")
  fi
  echo "$key: compared with '${since:-nothing}'" >&2
done

keys=$(printf '%s\n' "${changed[@]}" | jq -Rnc '[inputs | select(length > 0)]')
jq -rn --argjson keys "$keys" '
  [ {key: "opencode-server", dir: "opencode", target: "server", image: "opencode-image",
     version_from: "s/^ARG OPENCODE_VERSION=//p"},
    {key: "ci", dir: "ci", target: "ci", image: "ci-image",
     version_from: "s/^FROM node:\\([0-9.]*\\)-.*/\\1/p"} ]
  | map(select(.key as $k | $keys | index($k))) as $images
  | [ $images[] as $i | ({arch: "amd64", runner: "ubuntu-24.04"}, {arch: "arm64", runner: "ubuntu-24.04-arm"}) | $i + . ] as $builds
  | "images=\($images | tojson)", "matrix=\($builds | tojson)"'
