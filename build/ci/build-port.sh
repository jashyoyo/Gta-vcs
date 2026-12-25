#!/bin/bash
# Builds VCSNative for 32-bit ARM Linux and assembles the PortMaster zip. Runs in a debian:trixie container.
# usage: build-port.sh <gcc|zig> <generated-unit -O level> <pgo: off|use>
set -euo pipefail
TC="${1:-gcc}"; GEN_OPT="${2:-3}"; PGO="${3:-off}"
HERE="$(cd "$(dirname "$0")/../.." && pwd)"; W=/w; OUT="$HERE/out"
mkdir -p "$W" "$OUT"
export DEBIAN_FRONTEND=noninteractive
dpkg --add-architecture armhf
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates git cmake ninja-build pkg-config file xz-utils python3 python3-pip binutils
if [ "$TC" = gcc ]; then
  apt-get install -y -qq --no-install-recommends g++ crossbuild-essential-armhf libsdl2-dev:armhf libavcodec-dev:armhf libavformat-dev:armhf \
    libavutil-dev:armhf libswresample-dev:armhf libswscale-dev:armhf libegl-dev:armhf libgles-dev:armhf
  export PKG_CONFIG_PATH=/usr/lib/arm-linux-gnueabihf/pkgconfig PKG_CONFIG_LIBDIR=/usr/lib/arm-linux-gnueabihf/pkgconfig PKG_CONFIG_ALLOW_CROSS=1
  CPU='-mcpu=cortex-a7 -mtune=cortex-a35 -mfpu=neon-vfpv4 -mfloat-abi=hard'; TOOL="$HERE/build/toolchain-gcc-armhf.cmake"; LINK="-no-pie -Wl,-Ttext-segment=0x10000000"
  LIBDIRS=(/usr/lib/arm-linux-gnueabihf /lib/arm-linux-gnueabihf)
else
  apt-get install -y -qq --no-install-recommends libsdl2-dev libegl-dev libgles-dev
  pip install --quiet --break-system-packages 'ziglang==0.14.1' || pip install --quiet --break-system-packages ziglang
  mkdir -p "$W/zbin"
  for n in cc c++; do printf '#!/bin/sh\nexec python3 -m ziglang %s -target arm-linux-gnueabihf.2.31 -mcpu=cortex_a7 -mfloat-abi=hard "$@"\n' "$n" > "$W/zbin/zig-$n"; done
  printf '#!/bin/sh\nexec python3 -m ziglang ar "$@"\n' > "$W/zbin/zig-ar"; printf '#!/bin/sh\nexec python3 -m ziglang ranlib "$@"\n' > "$W/zbin/zig-ranlib"
  chmod +x "$W"/zbin/*
  export ZIG_WRAP_DIR="$W/zbin" STUB_ROOT="$W/stubs"
  bash "$HERE/build/zig/make-stubs.sh" "$W/zbin/zig-cc" "$STUB_ROOT"
  cp -r /usr/include/SDL2 /usr/include/EGL /usr/include/GLES2 /usr/include/KHR "$STUB_ROOT/include/"
  cp /usr/include/$(dpkg-architecture -qDEB_HOST_MULTIARCH)/SDL2/_real_SDL_config.h "$STUB_ROOT/include/SDL2/"
  export PKG_CONFIG_PATH="$STUB_ROOT/pc" PKG_CONFIG_LIBDIR="$STUB_ROOT/pc" PKG_CONFIG_ALLOW_CROSS=1
  CPU=''; TOOL="$HERE/build/zig/toolchain-zig-armhf.cmake"; LINK="-no-pie -Wl,--image-base=0x10000000"
  LIBDIRS=()
fi
bash "$HERE/build/apply-patches.sh" "$W"
mkdir -p "$W/build"
FLAGS="$CPU -ffp-contract=off -fno-pie -DPSPRECOMP_FASTMEM_IDENTITY -DSDL_DISABLE_IMMINTRIN_H"
if [ "$PGO" = use ] && [ "$TC" = gcc ] && ls "$W"/glos/pgo/*.gcda >/dev/null 2>&1; then
  cp -r "$W/glos/pgo" "$W/pgo"   # profile names encode /w/build/..., so the build dir must be /w/build
  FLAGS="$FLAGS -fprofile-use=$W/pgo -fprofile-correction -fprofile-partial-training -Wno-missing-profile -Wno-coverage-mismatch"
fi
cmake -S "$W/upstream" -B "$W/build" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$TOOL" -DCMAKE_BUILD_TYPE=Release \
  -DPSPRECOMP_PROFILE=vcs -DPSPRECOMP_VCS_GE_BACKEND=GLES2 -DPSPRECOMP_BUILD_TESTS=OFF -DPSPRECOMP_BUILD_PROFILE_TESTS=OFF \
  -DPSPRECOMP_AOT_ASSUME_NO_WRITE_WATCH=ON -DPSPRECOMP_AOT_PRODUCTION_FASTPATHS=ON -DPSPRECOMP_GENERATED_OPT_LEVEL="$GEN_OPT" \
  -DCMAKE_C_FLAGS="$FLAGS" -DCMAKE_CXX_FLAGS="$FLAGS" -DCMAKE_EXE_LINKER_FLAGS="$LINK"
ninja -C "$W/build" -j"$(nproc)" VCSNative
BIN="$W/build/bin/Release/VCSNative"; file "$BIN"
readelf -lW "$BIN" | grep -E ' LOAD' | head -2
echo "NEEDED:"; readelf -d "$BIN" | grep NEEDED
echo "max glibc symbol version: $(objdump -T "$BIN" | grep -oE 'GLIBC_[0-9.]+' | sort -Vu | tail -1)"
strip "$BIN" 2>/dev/null || true
# runtime libraries: FFmpeg 7.1 + its dependency closure (the real armhf libs; the device may not have them)
LIBS="$W/libs.armhf"; rm -rf "$LIBS"
if [ "$TC" = gcc ]; then python3 "$HERE/build/ci/collect_libs.py" "$BIN" "$LIBS" "${LIBDIRS[@]}"
else
  apt-get install -y -qq --no-install-recommends libavcodec61:armhf libavformat61:armhf libavutil59:armhf libswresample5:armhf libswscale8:armhf
  python3 "$HERE/build/ci/collect_libs.py" "$BIN" "$LIBS" /usr/lib/arm-linux-gnueabihf /lib/arm-linux-gnueabihf
fi
mkdir -p "$OUT/licenses-libs"; cp /usr/share/doc/*/copyright "$OUT/licenses-libs/" 2>/dev/null || true
python3 "$HERE/build/ci/assemble.py" "$HERE/portmaster" "$BIN" "$LIBS" "$OUT/jashgtavcs-$TC.zip"
