#!/bin/sh
set -eu

# Build on the Linux AMD64 benchmark worker with Odin dev-2026-11 and static libc.
# Set AOC_MICROARCH=generic for a portable build or when testing under emulation.
cd "$(dirname "$0")/../.."
mkdir -p dist
exec odin build . -target:linux_amd64 -out:dist/kcen-aoc \
    -o:speed "-microarch:${AOC_MICROARCH:-native}" \
    -no-bounds-check -no-type-assert -disable-assert \
    -extra-linker-flags:"-static -s"
