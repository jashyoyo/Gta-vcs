# Status: what is verified and what is not

## Verified in this repository's development environment (Linux sandbox)
- Upstream pinned (`build/upstream.lock`); `build/apply-patches.sh` run from a fresh clone: upstream's 19 patches
  and mine (0020, 0021) all apply.
- Patched GLES 2 backend (`ge_gpu_backend_gles2.cpp`) compiles for 32-bit ARM with GCC 13 (arm-linux-gnueabihf);
  its object needs only SDL2/EGL symbols - no `/dev/mali`, `/dev/fb0` or vendor window type remain.
- Zig (clang) cross toolchain: CMake configure OK; all 37 hand-written translation units compile for
  `arm-linux-gnueabihf` glibc 2.31 after patch 0021; sampled generated units compile. Zig links libc++
  statically and needs `--image-base=0x10000000` (not `-Ttext-segment`).
- Scripts parse (bash -n, python compile, YAML, JSON).

## NOT verified
- A complete build/link of `VCSNative` (the sandbox had 1 CPU; ~236 units). Neither route has produced a final binary yet.
- Running on any RK3326 device. Unknown: armhf userland + 32-bit Mesa Panfrost/SDL2-KMSDRM presence on dArkOS4Clones,
  glibc >= 2.38 and GCC 14 libstdc++ for the `gcc` build, whether SDL KMSDRM works while EmulationStation/PortMaster hold the display.
- Performance on Cortex-A35 / Mali-G31. Shaders and tuning were made for a Mali-400; Panfrost may need changes.
- G80CA clone: no specification verified; the config assumes a 640x480 4:3 screen like the R36S.
- Numerical parity of the Zig/clang build with the GCC build (the gcc route matches upstream's toolchain).
- Threading: the GE render thread now makes the SDL GL context current from a thread other than the creator.
- The bundled FFmpeg dependency closure is large; a slim custom FFmpeg would be safer for minimal 32-bit userlands.
- The GitHub workflow, `port.json`, and `Prepare-GameData.ps1` have not been executed.

## Likely first failures and where to look
| Symptom | Cause / action |
|---|---|
| "No 32-bit (armhf) userland" | dArkOS image lacks armhf loader; this port cannot run there without a 32-bit rootfs |
| "Missing 32-bit libraries" | `log.txt` lists them; armhf SDL2/EGL/GLESv2/libdrm must come from the OS |
| `version GLIBC_2.38 not found` | rebuild with `toolchain = zig` |
| `SDL video init failed` / black screen | try `SDL_VIDEODRIVER` other than kmsdrm; check EmulationStation holds the DRM device |
| `SDL_GL_CreateContext failed` | no 32-bit GLES 2 Mesa driver |
