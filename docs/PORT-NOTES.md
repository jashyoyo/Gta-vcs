# Reused vs replaced

| Component | Decision |
|---|---|
| Generated game code (~230 units), PSPRecomp runtime, VFPU/NEON paths, identity fastmem | **Reused** unchanged (hand-edited only for Clang, patch 0021) |
| GLES 2 GE renderer, shader cache, texture cache, draw batching | **Reused** |
| SDL input / SDL audio, FFmpeg media decoding | **Reused** |
| Display/window/EGL creation (Mali fbdev window, `/dev/mali`, `/dev/fb0` size probe) | **Replaced** (patch 0020: SDL2 window + GLES 2 context; presentation through `SDL_GL_SwapWindow`) |
| `glos-gpu`, `glos-gpu-switch`, `fbpan.so`, `glos_fbfix.ko`, `mali.ko`, libMali, `.puppy`, `start.sh` | **Removed** (GA36-MB / goodluckOS / Allwinner specific; not redistributed) |
| Mali-400 shader-cache `.bin` files | **Removed** (GPU-specific; rebuilt at runtime) |
| Start+Select quit | goodluckOS launcher did it; **replaced** by gptokeyb hotkey |
| Stick scale 1.5 (GA36 sticks) | default 1.0 here (`VCS_STICK_SCALE`) |

The recompiled code is baked into a 32-bit ARMv7 executable, so this port stays 32-bit (the Cortex-A35 runs it in
AArch32). A 64-bit build would need upstream changes (guest memory at identity addresses, ARM32 assumptions) and was not attempted.

## Environment knobs (launcher)
`VCS_FPS_CAP` (30), `VCS_STICK_SCALE` (1.0), `VCS_STICK_DEADZONE` (0.20), `SDL_VIDEODRIVER` (kmsdrm); config in `jashgtavcs/config/VCSNative.ini`.
