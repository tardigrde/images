# CI image for jobs that run an Electron app under Xvfb, for example the
# Obsidian plugin e2e suite: `xvfb-run -a npm run verify -- app`.
# Builds for linux/amd64 and linux/arm64.
#
# The base is the official Node image (Debian trixie slim), pinned by tag and
# digest, so Renovate and Dependabot bump both together. The tag of this image
# is that Node version.
FROM node:24.24.0-trixie-slim@sha256:dba4ec110a0d6a2f5c030319586a231e634325e344b80577e25f9cbf303aa6f7 AS ci

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

# Tools a CI job uses (git for actions/checkout), then what a headless
# Chromium or Electron app needs: Playwright's "chromium" list for debian13
# plus basic fonts, the Electron extras (GTK, libsecret, libxss, libxtst), and
# Xvfb. The app itself (for example Obsidian) is downloaded by the job.
# DejaVu is the default sans font of a GitHub ubuntu runner; layout tests that
# measure wrapping fail with a different fallback font.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git jq tini unzip xz-utils \
      fontconfig fonts-dejavu-core fonts-liberation fonts-noto-color-emoji \
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
      libcairo2 libcups2t64 libdbus-1-3 libdrm2 libfontconfig1 libfreetype6 \
      libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 \
      libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 \
      libxrandr2 \
      libgtk-3-0t64 libsecret-1-0 libxss1 libxtst6 \
      xauth xvfb \
 && rm -rf /var/lib/apt/lists/*

# Root on purpose: actions/checkout and npm caches expect a writable workspace
# owned by the job user, which is root in a container job. As root, Electron
# and Chromium need `--no-sandbox`.
WORKDIR /github/workspace
# tini as PID 1 for `docker run ... xvfb-run ...`: xvfb-run waits for Xvfb's
# SIGUSR1, which never arrives when xvfb-run itself is PID 1. (A GitHub
# `container:` job replaces the entrypoint and runs steps with `docker exec`.)
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["bash"]

# --- review: the ci image plus what an agent PR reviewer needs --------------
# For a GitHub `container:` job that runs a headless opencode reviewer. It adds
# the opencode CLI, gh, ripgrep, and an unprivileged user `agent` (uid 1001).
# The job runs as root (see above) and starts the model-key proxy and the agent
# as different users with `runuser -u <user> --`, so a command the agent runs
# cannot read the key of the proxy process. The key never goes into the image.
# Versions and checksums are the same as opencode/Dockerfile.
FROM ci AS review

ARG TARGETARCH
# Renovate bumps the version ARG only. The SHA-256 ARGs must change with it: run
# scripts/sync-checksums.sh on the Renovate branch.
# renovate: datasource=github-releases depName=anomalyco/opencode extractVersion=^v(?<version>.+)$
ARG OPENCODE_VERSION=2.3.2
ARG OPENCODE_SHA256_arm64=9d10185acdb72336e086e699ca363a6065f410fd3c1caed0dc8046e95ac06ccb
ARG OPENCODE_SHA256_amd64=563b5d663637226b6e3bb4bb6803281bc39b0d2cd88db06d674b6420aab009b0
# renovate: datasource=github-releases depName=cli/cli extractVersion=^v(?<version>.+)$
ARG GH_VERSION=2.104.0
ARG GH_SHA256_arm64=cb34cefc6f4e77b90731374a2b737516bb8f3033c6ca46aa949e5344f68069e3
ARG GH_SHA256_amd64=98cb101ad87dbbd3f6b2f2bfcbd43197ccd07643140121d8a9cfaa91eadbc24e

RUN apt-get update \
 && apt-get install -y --no-install-recommends ripgrep \
 && rm -rf /var/lib/apt/lists/*

RUN case "$TARGETARCH" in \
      arm64) oc=arm64; ghx=arm64; oc_sum=$OPENCODE_SHA256_arm64; gh_sum=$GH_SHA256_arm64 ;; \
      amd64) oc=x64;   ghx=amd64; oc_sum=$OPENCODE_SHA256_amd64; gh_sum=$GH_SHA256_amd64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && cd /tmp \
 && curl -fsSLo oc.tgz "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-${oc}.tar.gz" \
 && echo "${oc_sum}  oc.tgz" | sha256sum -c - \
 && tar -xzf oc.tgz && install -m 0755 opencode /usr/local/bin/opencode \
 && curl -fsSLo gh.tgz "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${ghx}.tar.gz" \
 && echo "${gh_sum}  gh.tgz" | sha256sum -c - \
 && tar -xzf gh.tgz && install -m 0755 "gh_${GH_VERSION}_linux_${ghx}/bin/gh" /usr/local/bin/gh \
 && rm -rf /tmp/*

RUN useradd --create-home --uid 1001 --shell /bin/bash agent
