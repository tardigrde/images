# syntax=docker/dockerfile:1
# opencode server image. Builds for linux/amd64 and linux/arm64.
# Debian slim (glibc), git, gh, mise, ripgrep. Toolchains (mise) and browsers
# (Playwright) install at runtime.
#
# Keep version ARGs out of the `os` stage. An ARG is part of the cache key of
# every RUN after it, so a version bump would rebuild the apt layers too, and
# every node would download the whole image again.

FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS os

SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash ca-certificates curl git jq less openssh-client procps ripgrep \
      tini unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*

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


# --- one stage per tool ------------------------------------------------------
# Renovate bumps the version ARG only. The SHA-256 ARGs must change with it: run
# scripts/sync-checksums.sh on the Renovate branch.
FROM os AS opencode
ARG TARGETARCH
# renovate: datasource=github-releases depName=anomalyco/opencode extractVersion=^v(?<version>.+)$
ARG OPENCODE_VERSION=2.7.0
ARG OPENCODE_SHA256_arm64=15ed34ebf68256a86b808ccbd99d32e9ab654186487c06d8199acb662edb498a
ARG OPENCODE_SHA256_amd64=da3079ad0a80fa2c4c751ac5a14e1d6f7877f2529cbc417a039fe563e7171c60
RUN case "$TARGETARCH" in \
      arm64) a=arm64; sum=$OPENCODE_SHA256_arm64 ;; \
      amd64) a=x64;   sum=$OPENCODE_SHA256_amd64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && curl -fsSLo /tmp/dl "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-${a}.tar.gz" \
 && echo "${sum}  /tmp/dl" | sha256sum -c - \
 && mkdir /out && tar --no-same-owner -xzf /tmp/dl -C /out opencode && chmod 0755 /out/opencode && rm /tmp/dl

FROM os AS gh
ARG TARGETARCH
# renovate: datasource=github-releases depName=cli/cli extractVersion=^v(?<version>.+)$
ARG GH_VERSION=2.108.0
ARG GH_SHA256_arm64=46bb1b078dc84ce817b6a14dc1eeb3e1d7c7e6c16f61a84b73ed8a2f4466df02
ARG GH_SHA256_amd64=09e70fd99387e52be0194131aafbac111d3404970ccc0a936f77654bba5f691e
RUN case "$TARGETARCH" in \
      arm64) sum=$GH_SHA256_arm64 ;; \
      amd64) sum=$GH_SHA256_amd64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && dir="gh_${GH_VERSION}_linux_${TARGETARCH}" \
 && curl -fsSLo /tmp/dl "https://github.com/cli/cli/releases/download/v${GH_VERSION}/${dir}.tar.gz" \
 && echo "${sum}  /tmp/dl" | sha256sum -c - \
 && mkdir /out && tar --no-same-owner -xzf /tmp/dl -C /out --strip-components=2 "${dir}/bin/gh" && chmod 0755 /out/gh && rm /tmp/dl

FROM os AS mise
ARG TARGETARCH
# renovate: datasource=github-releases depName=jdx/mise extractVersion=^v(?<version>.+)$
ARG MISE_VERSION=2026.12.22
ARG MISE_SHA256_arm64=fefd730df3d53ff0049cc8d376c7e06fe982cce05db4dbbfd617494c2d805f18
ARG MISE_SHA256_amd64=43f7f3f2176f0cbf5ff69345604c86d55d6dacf062a73c5a4805b952afe406c0
RUN case "$TARGETARCH" in \
      arm64) a=arm64; sum=$MISE_SHA256_arm64 ;; \
      amd64) a=x64;   sum=$MISE_SHA256_amd64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && curl -fsSLo /tmp/dl "https://github.com/jdx/mise/releases/download/v${MISE_VERSION}/mise-v${MISE_VERSION}-linux-${a}" \
 && echo "${sum}  /tmp/dl" | sha256sum -c - \
 && mkdir /out && mv /tmp/dl /out/mise && chmod 0755 /out/mise

# --- server ------------------------------------------------------------------
FROM os AS server
# One layer per tool: a version bump changes only that layer.
COPY --link --from=gh /out/gh /usr/local/bin/gh
COPY --link --from=mise /out/mise /usr/local/bin/mise
COPY --link --from=opencode /out/opencode /usr/local/bin/opencode

ENV HOME=/workspace \
    PATH=/workspace/.local/share/mise/shims:/workspace/.local/bin:/usr/local/bin:/usr/bin:/bin

USER 1000:1000
WORKDIR /workspace
EXPOSE 4096
ENTRYPOINT ["/usr/bin/tini", "--", "opencode"]
CMD ["serve", "--hostname", "0.0.0.0", "--port", "4096"]
