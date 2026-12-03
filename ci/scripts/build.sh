#!/bin/sh
set -eu

# Build on the Linux AMD64 benchmark worker with Odin dev-2026-11 and static libc.
cd "$(dirname "$0")/../.."
mkdir -p dist
exec odin build . -out:dist/kcen-aoc \
    -o:speed -microarch:native \
    -no-bounds-check -no-type-assert -disable-assert \
    -extra-linker-flags:"-static -s"
