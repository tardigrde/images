# images

My container images. One folder per image family:

- `opencode/`: image for [opencode](https://github.com/anomalyco/opencode) (`opencode-image`).
- `ci/`: `ci-image`, for CI jobs that run an Electron app under Xvfb, for example the Obsidian plugin e2e suite (amd64 and arm64). Root, so Electron needs `--no-sandbox`. Tags: the Node version of its base image, `latest`, and `<version>-<git sha>`.

The repo was called `opencode-image` until 2026-11-21. The package names did not change.

## opencode image

Container image for [opencode](https://github.com/anomalyco/opencode). Debian
`trixie-slim` (glibc) with `git`, `gh`, `ripgrep`, `curl`, `jq`, `mise`, and
`tini`. Builds for `linux/amd64` and `linux/arm64`.

Nothing private goes into the image. Tokens and repos come in at runtime.

| Image | For | User | Entrypoint |
| --- | --- | --- | --- |
| `ghcr.io/tardigrde/opencode-image` | An opencode server, for example on a small arm64 k3s node | `opencode` (uid 1000) | `opencode` |

Tags: `<opencode version>`, `latest`, and `<opencode version>-<git sha>`. The
version is the opencode CLI inside the image (2.x).

`opencode/Dockerfile` has an `os` stage with the apt packages, one stage per
downloaded tool, and a `server` stage that copies each tool into its own layer.
So a version bump changes only one layer. The `server` stage is last, so a plain
`docker build .` gives the server image.

## server

- `HOME` is `/workspace`. Mount a volume there: repos, opencode data, mise
  toolchains and caches survive restarts.
- Default command: `opencode serve --hostname 0.0.0.0 --port 4096`.

```sh
docker build --target server -t opencode-image:test opencode/
docker run --rm opencode-image:test --version
```

## Build

GitHub Actions builds each image natively on an amd64 runner and an arm64
runner (no QEMU), pushes each by digest, then joins the two into one multi-arch
tag. Pull requests build and smoke-test both architectures but push nothing.
Only changed images are built and published (`scripts/plan-builds.sh`). To build
everything, run the workflow by hand.

## Update a version

Edit the `ARG` lines in `opencode/Dockerfile`: `OPENCODE_VERSION`, plus the
sha256 for each arch. Get the sha256 from the release asset `digest`:

```sh
gh api repos/anomalyco/opencode/releases/latest \
  -q '.assets[] | select(.name|test("^opencode-linux-(arm64|x64).tar.gz$")) | "\(.name) \(.digest)"'
```

Same for `cli/cli` (gh) and `jdx/mise`.

Renovate (self-hosted, in the home-cluster repo) updates the versions, the base
images and the actions.

## Add a variant

Add a stage that starts `FROM os AS <name>`. Then add the image to
`scripts/plan-builds.sh` and a smoke test case to `.github/workflows/build.yml`.
