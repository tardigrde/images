# Misc opencode images. One Dockerfile, a shared tool layer, one stage per use case:
#   server  opencode server for a k3s node (non-root, HOME=/workspace). Default stage.
#   eval    root image for agent evals (Harbor): V2 CLI pre-installed, no entrypoint.
#   ci      root image for CI jobs that run Electron apps under Xvfb (the Obsidian
#           plugin e2e suite): Node, the desktop libraries, xvfb. No app binaries:
#           a job downloads the app it tests (Obsidian's license forbids shipping it).
# Both build for linux/amd64 and linux/arm64.
# Debian slim (glibc), git, gh, mise, ripgrep. Toolchains (mise) and browsers
# (Playwright) install at runtime.
FROM debian:trixie-slim@sha256:a72b4433de1cf7d6bae0c4cee74d0547f58601a643b3375f070c51600d63b6b2 AS base

ARG TARGETARCH
ARG OPENCODE_VERSION=2.3.2
ARG OPENCODE_SHA256_arm64=9d10185acdb72336e086e699ca363a6065f410fd3c1caed0dc8046e95ac06ccb
ARG OPENCODE_SHA256_amd64=563b5d663637226b6e3bb4bb6803281bc39b0d2cd88db06d674b6420aab009b0
ARG GH_VERSION=2.104.0
ARG GH_SHA256_arm64=cb34cefc6f4e77b90731374a2b737516bb8f3033c6ca46aa949e5344f68069e3
ARG GH_SHA256_amd64=98cb101ad87dbbd3f6b2f2bfcbd43197ccd07643140121d8a9cfaa91eadbc24e
ARG MISE_VERSION=2026.11.9
ARG MISE_SHA256_arm64=b8dd05af6447cee933928664982a8cb2fa646e6951cfc8539db23ce2554a7b04
ARG MISE_SHA256_amd64=f13f3e5ec88807e0161669b3aa07a91d84478cdf1e95b5b92b63f85a25d42395

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash ca-certificates curl git jq less openssh-client procps ripgrep \
      tini unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*

RUN case "$TARGETARCH" in \
      arm64) oc=arm64; ghx=arm64; mx=arm64; \
             oc_sum=$OPENCODE_SHA256_arm64; gh_sum=$GH_SHA256_arm64; m_sum=$MISE_SHA256_arm64 ;; \
      amd64) oc=x64;   ghx=amd64; mx=x64; \
             oc_sum=$OPENCODE_SHA256_amd64; gh_sum=$GH_SHA256_amd64; m_sum=$MISE_SHA256_amd64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && cd /tmp \
 && curl -fsSLo oc.tgz "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-${oc}.tar.gz" \
 && echo "${oc_sum}  oc.tgz" | sha256sum -c - \
 && tar -xzf oc.tgz && install -m 0755 opencode /usr/local/bin/opencode \
 && curl -fsSLo gh.tgz "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${ghx}.tar.gz" \
 && echo "${gh_sum}  gh.tgz" | sha256sum -c - \
 && tar -xzf gh.tgz && install -m 0755 "gh_${GH_VERSION}_linux_${ghx}/bin/gh" /usr/local/bin/gh \
 && curl -fsSLo mise "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-${mx}" \
 && echo "${m_sum}  mise" | sha256sum -c - \
 && install -m 0755 mise /usr/local/bin/mise \
 && rm -rf /tmp/*

# --- eval: opencode V2 CLI pre-installed where Harbor looks for it -----------
# Harbor's opencode-v2 agent skips its own install when the CLI is already at
# $HOME/.harbor/agents/opencode-v2 (about 2 minutes saved per trial). The CLI is a
# native binary; Node is needed to install it only, so it stays in this build stage.
FROM base AS v2-build
ARG OPENCODE_V2_VERSION=2.3.0
RUN apt-get update \
 && apt-get install -y --no-install-recommends nodejs npm \
 && rm -rf /var/lib/apt/lists/*
RUN npm install --prefix /root/.harbor/agents/opencode-v2 --no-audit --no-fund "@opencode/cli@${OPENCODE_V2_VERSION}" \
 && /root/.harbor/agents/opencode-v2/node_modules/.bin/opencode --version

FROM base AS eval
# Root and no opencode entrypoint: Harbor installs its agent and runs commands as root.
COPY --from=v2-build /root/.harbor /root/.harbor
WORKDIR /app
CMD ["bash"]

# Node for the desktop stage (Node 24 LTS; the Obsidian plugin needs >= 24).
FROM node:24.23.0-trixie-slim@sha256:83079001d4ca6bf276035aa1c7b819b9542fc87a858a4fdc52ccc014bbf92143 AS node

# --- desktop: what a browser or an Electron app needs, headless ------------
# System libraries for Playwright's headless Chromium (its "chromium" list for
# debian13, plus basic fonts), the Electron extras (GTK, libsecret, libxss,
# libxtst), Xvfb, and Node. The browser or app itself installs at runtime: a
# non-root user cannot apt install, and some apps may not be redistributed.
FROM base AS desktop
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      fontconfig fonts-liberation fonts-noto-color-emoji \
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
      libcairo2 libcups2t64 libdbus-1-3 libdrm2 libfontconfig1 libfreetype6 \
      libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 \
      libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 \
      libxrandr2 \
      libgtk-3-0t64 libsecret-1-0 libxss1 libxtst6 \
      xauth xvfb \
 && rm -rf /var/lib/apt/lists/*
# Node from the official image (same Debian release), pinned by tag and digest
# so Renovate and Dependabot bump both together.
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
 && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
 && node --version && npm --version

# --- ci: CI jobs that run an Electron app under Xvfb (root) ------------------
# For example the Obsidian plugin e2e job: `xvfb-run -a npm run verify -- app`.
# Root on purpose: actions/checkout and npm caches expect a writable workspace
# owned by the job user, which is root in a container job. As root, Electron
# and Chromium need `--no-sandbox`.
FROM desktop AS ci
WORKDIR /github/workspace
# tini as PID 1 for `docker run ... xvfb-run ...`: xvfb-run waits for Xvfb's
# SIGUSR1, which never arrives when xvfb-run itself is PID 1. (A GitHub
# `container:` job replaces the entrypoint with `tail -f /dev/null` and runs
# steps with `docker exec`, so there xvfb-run is never PID 1 anyway.)
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["bash"]

# --- server: keep last so a plain `docker build .` is still the server image -
FROM desktop AS server
# HOME is the workspace volume: repos, opencode data, mise, caches survive restarts.
RUN useradd --uid 1000 --user-group --home-dir /workspace --no-create-home --shell /bin/bash opencode \
 && mkdir -p /workspace && chown opencode:opencode /workspace

# NPM_CONFIG_PREFIX: `npm install -g` as uid 1000 goes to ~/.local (on PATH),
# not to the root-owned /usr/local.
ENV HOME=/workspace \
    NPM_CONFIG_PREFIX=/workspace/.local \
    PATH=/workspace/.local/share/mise/shims:/workspace/.local/bin:/usr/local/bin:/usr/bin:/bin

USER 1000:1000
WORKDIR /workspace
EXPOSE 4096
ENTRYPOINT ["/usr/bin/tini", "--", "opencode"]
CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
