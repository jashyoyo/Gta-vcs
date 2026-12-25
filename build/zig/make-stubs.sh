#!/bin/bash
# Link-time stub libraries for the Zig route: <out-dir>/lib/*.so + pkg-config files.
# usage: make-stubs.sh <zig-cc-wrapper> <out-dir>
set -euo pipefail
CC="$1"; OUT="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$OUT/lib" "$OUT/pc" "$OUT/include"
while read -r sym so; do
  { while read -r s; do echo "void $s(void){}"; done < "$HERE/stubs/$sym"; } > "$OUT/$so.c"
  "$CC" -shared -nostdlib -Wl,-soname,"$so" -o "$OUT/lib/$so" "$OUT/$so.c"
  base="${so%%.so*}"; ln -sf "$so" "$OUT/lib/$base.so"
done < "$HERE/stubs/soname-map.txt"
ln -sf libSDL2-2.0.so.0 "$OUT/lib/libSDL2.so"
for p in egl:EGL glesv2:GLESv2; do printf 'Name: %s\nDescription: link stub\nVersion: 1.5\nCflags: -I%s/include\nLibs: -L%s/lib -l%s\n' "${p%%:*}" "$OUT" "$OUT" "${p##*:}" > "$OUT/pc/${p%%:*}.pc"; done
printf 'Name: sdl2\nDescription: link stub\nVersion: 2.30.0\nCflags: -I%s/include/SDL2 -D_REENTRANT\nLibs: -L%s/lib -lSDL2\n' "$OUT" "$OUT" > "$OUT/pc/sdl2.pc"
echo "stubs in $OUT (headers must be copied to $OUT/include: SDL2, EGL, GLES2, KHR)"
