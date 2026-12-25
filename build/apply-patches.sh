#!/bin/bash
# Fetches the pinned upstream sources and applies, in order:
#   1. glOSports patches 0001-0019 (GLES 2 backend, SDL input/audio, speed work, generated code)
#   2. this project's patches (patches/00NN-*.patch)
# usage: apply-patches.sh <work-dir>      -> <work-dir>/upstream (patched), <work-dir>/glos (patch source, PGO data)
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${1:?usage: apply-patches.sh <work-dir>}"
. "$HERE/build/upstream.lock"
mkdir -p "$WORK"
[ -d "$WORK/glos/.git" ]     || git clone -q "$GLOS_REPO" "$WORK/glos"
git -C "$WORK/glos" checkout -q "$GLOS_COMMIT"
if [ -d "$WORK/upstream/.git" ]; then git -C "$WORK/upstream" checkout -q -f "$RECOMP_COMMIT" && git -C "$WORK/upstream" clean -fdq
else git clone -q "$RECOMP_REPO" "$WORK/upstream" && git -C "$WORK/upstream" checkout -q "$RECOMP_COMMIT"; fi
apply() { # $1 = patch file
  case "$1" in
    *.xz) xz -dc "$1" | git -C "$WORK/upstream" apply --whitespace=nowarn ;;
    *)    git -C "$WORK/upstream" apply --whitespace=nowarn "$1" ;;
  esac
  echo "applied $(basename "$1")"
}
for p in "$WORK"/glos/patches/[0-9]*; do apply "$p"; done
for p in "$HERE"/patches/[0-9]*.patch; do apply "$p"; done
echo "OK: $WORK/upstream is patched."
