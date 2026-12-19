# opencode server image: a shared tool layer, then the server stage.
# Builds for linux/amd64 and linux/arm64.
# Debian slim (glibc), git, gh, mise, ripgrep. Toolchains (mise) and browsers
# (Playwright) install at runtime.
FROM debian:trixie-slim@sha256:353279db7fe205451ab3aaf24621c31ce51c344b72fc8a1e9e8003dc03833747 AS base

ARG TARGETARCH
# Renovate bumps the version ARG only. The SHA-256 ARGs must change with it: run
# scripts/sync-checksums.sh on the Renovate branch.
# renovate: datasource=github-releases depName=anomalyco/opencode extractVersion=^v(?<version>.+)$
ARG OPENCODE_VERSION=2.6.4
ARG OPENCODE_SHA256_arm64=14416c34a8b777a9f4f1631eb17b6c4d075c0c7b9a715d45eb7782217437af19
ARG OPENCODE_SHA256_amd64=df2551f1e95cb7f2a2582643303693faf09d0cda16689d5f9f7b1ff380bdd170
# renovate: datasource=github-releases depName=cli/cli extractVersion=^v(?<version>.+)$
ARG GH_VERSION=2.108.0
ARG GH_SHA256_arm64=46bb1b078dc84ce817b6a14dc1eeb3e1d7c7e6c16f61a84b73ed8a2f4466df02
ARG GH_SHA256_amd64=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e
# renovate: datasource=github-releases depName=jdx/mise extractVersion=^v(?<version>.+)$
ARG MISE_VERSION=2026.12.12
ARG MISE_SHA256_arm64=5e5eaeefa5d7fcb82194ebda95259fc10829c945f734cf96b15b452f7f409266
ARG MISE_SHA256_amd64=cc98a038f7c1cc65842e94f2f6640c030f992482163f50cdb86f38232b6a7a7b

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

# --- server ------------------------------------------------------------------
FROM base AS server
# System libraries for Playwright's headless Chromium (its "chromium" list for
# debian13, plus basic fonts). The browser itself installs at runtime into
# /workspace: a non-root user cannot apt install.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      fontconfig fonts-liberation fonts-noto-color-emoji \
      libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatspi2.0-0t64 \
      libcairo2 libcups2t64 libdbus-1-3 libdrm2 libfontconfig1 libfreetype6 \
      libgbm1 libglib2.0-0t64 libnspr4 libnss3 libpango-1.0-0 libx11-6 \
      libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 \
      libxrandr2 \
 && rm -rf /var/lib/apt/lists/*
# HOME is the workspace volume: repos, opencode data, mise, caches survive restarts.
RUN useradd --uid 1000 --user-group --home-dir /workspace --no-create-home --shell /bin/bash opencode \
 && mkdir -p /workspace && chown opencode:opencode /workspace

ENV HOME=/workspace \
    PATH=/workspace/.local/share/mise/shims:/workspace/.local/bin:/usr/local/bin:/usr/bin:/bin

USER 1000:1000
WORKDIR /workspace
EXPOSE 4096
ENTRYPOINT ["/usr/bin/tini", "--", "opencode"]
CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
