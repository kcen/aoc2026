# syntax=docker/dockerfile:1

# --- Stage 1: Build Environment ---
FROM ubuntu:24.04 AS builder

ENV DEBIAN_FRONTEND=noninteractive
ARG ODIN_VERSION=dev-2026-11
ARG TARGETARCH

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    clang \
    llvm \
    lld \
    && rm -rf /var/lib/apt/lists/*

# Install prebuilt Odin compiler for Linux (x86_64 or arm64)
WORKDIR /opt/odin
RUN case "$TARGETARCH" in amd64|arm64) ;; *) echo "Unsupported target: $TARGETARCH" >&2; exit 1 ;; esac && \
    curl -fsSL "https://github.com/odin-lang/Odin/releases/download/${ODIN_VERSION}/odin-linux-${TARGETARCH}-${ODIN_VERSION}.tar.gz" \
    | tar -xz --strip-components=1

ENV PATH="/opt/odin:${PATH}"

# Copy project files (main + local packages; inputs are mounted at runtime)
WORKDIR /src
COPY main.odin ./
COPY aoc/ ./aoc/
COPY days/ ./days/

# Build a statically linked, stripped, maximum-speed binary.
# Omit -microarch:native in Docker so the image runs on any host CPU.
RUN odin build . \
    -out:/aoc-kcen \
    -o:speed \
    -no-bounds-check \
    -no-type-assert \
    -disable-assert \
    -extra-linker-flags:"-static -s"

# --- Stage 2: Zero-Overhead Scratch Runtime ---
FROM scratch

COPY --from=builder /aoc-kcen /aoc-kcen

ENTRYPOINT ["/aoc-kcen"]
