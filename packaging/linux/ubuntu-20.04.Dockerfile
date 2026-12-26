# Build the Linux release payload against Ubuntu 20.04's glibc 2.31.
#
# The runner selects the matching arm64 image because release.yml runs this on an
# ubuntu-24.04-arm host. The application loads X11, Wayland, xkbcommon and the GPU
# libraries at runtime, so their development headers are build inputs only.
ARG BASE_IMAGE=ubuntu:20.04
FROM ${BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive
ARG GITHUB_MIRROR=https://github.com
ARG NFPM_VERSION=2.47.0
ARG NFPM_SHA256=27419eb382695a7942be8ad52259f3ec1854fad001b3ae4baed34ce39a223b97
ARG NFPM_URL=""
ARG RUST_VERSION=1.101.0

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        binutils \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        desktop-file-utils \
        file \
        git \
        libgl1-mesa-dev \
        libwayland-dev \
        libx11-dev \
        libxi-dev \
        libxkbcommon-dev \
        libxrandr-dev \
        pkg-config \
        python3 \
        python3-yaml \
    && rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    url="${NFPM_URL:-${GITHUB_MIRROR}/goreleaser/nfpm/releases/download/v${NFPM_VERSION}/nfpm_${NFPM_VERSION}_arm64.deb}"; \
    curl --proto '=https,http' -fsSL -o /tmp/nfpm.deb "$url"; \
    printf '%s  %s\n' "$NFPM_SHA256" /tmp/nfpm.deb | sha256sum -c -; \
    dpkg -i /tmp/nfpm.deb; \
    rm -f /tmp/nfpm.deb

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:${PATH}

RUN curl --proto '=https' --tlsv1.2 -fsSL \
        https://sh.rustup.rs \
        -o /tmp/rustup-init.sh \
    && sh /tmp/rustup-init.sh \
        -y \
        --no-modify-path \
        --profile minimal \
        --default-toolchain "$RUST_VERSION" \
    && rm -f /tmp/rustup-init.sh \
    && chmod -R a+rX /usr/local/rustup /usr/local/cargo
