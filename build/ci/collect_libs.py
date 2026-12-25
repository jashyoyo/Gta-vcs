#!/usr/bin/env python3
"""Collect the armhf shared-library closure the game needs, minus what the handheld must provide.

usage: collect_libs.py <binary> <libdir> <outdir> [<libdir>...]
Walks DT_NEEDED with readelf, copying every library found in the given armhf library dirs.
Never bundled: glibc, libstdc++/libgcc, the GPU stack, SDL2, audio servers and libdrm
(bundling those would shadow the handheld's own, matching drivers)."""
import os, re, shutil, subprocess, sys
EXCLUDE = re.compile(r"^(libc|libm|libdl|libpthread|librt|libresolv|libutil|libnsl|libanl|libBrokenLocale|ld-linux-armhf)\.so"
    r"|^(libstdc\+\+|libgcc_s|libatomic)\.so|^(libEGL|libGLESv[12]|libGLdispatch|libGL|libGLX|libOpenGL|libgbm|libdrm.*|libwayland.*|libSDL2.*|libasound|libpulse.*|libpipewire.*|libudev|libsystemd|libdbus-1|libmali.*)\.so")
def needed(path):
    out = subprocess.run(["readelf", "-d", path], capture_output=True, text=True).stdout
    return re.findall(r"\(NEEDED\)\s+Shared library: \[([^\]]+)\]", out)
def find(name, dirs):
    for d in dirs:
        p = os.path.join(d, name)
        if os.path.exists(p): return os.path.realpath(p), p
    return None, None
def main():
    binary, outdir, dirs = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(outdir, exist_ok=True)
    seen, todo, missing = set(), needed(binary), []
    while todo:
        n = todo.pop()
        if n in seen or EXCLUDE.match(n): continue
        seen.add(n)
        real, link = find(n, dirs)
        if real is None: missing.append(n); continue
        shutil.copy2(real, os.path.join(outdir, n))
        todo += needed(real)
    print(f"bundled {len(seen) - len(missing)} libraries into {outdir}")
    if missing: print("NOT FOUND (device must provide):", ", ".join(sorted(missing)))
main()
