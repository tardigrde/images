# CI image for jobs that run an Electron app under Xvfb, for example the
# Obsidian plugin e2e suite: `xvfb-run -a npm run verify -- app`.
# Builds for linux/amd64 and linux/arm64.
#
# The base is the official Node image (Debian trixie slim), pinned by tag and
# digest, so Renovate and Dependabot bump both together. The tag of this image
# is that Node version.
FROM node:26.15.1-trixie-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS ci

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
