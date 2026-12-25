# JASH GTA VCS PORTMASTER

Native Linux PortMaster port of **GTA: Vice City Stories** for **RK3326 handhelds** (R36S, G80CA clone),
first target OS **dArkOS4Clones**. It adapts the PSP static recompilation
[glOSports-gtavcs-psp](https://github.com/nyakaspeter/glOSports-gtavcs-psp) - it does **not** use PPSSPP.

> **Status: experimental, not yet run on a device.** The source adaptation compiles; a full binary has not
> been built or booted yet. Read `docs/STATUS.md` before expecting anything to work.

## How it works
The game's MIPS code was recompiled ahead of time into C++ (upstream). That code, the runtime, the GLES 2
renderer, audio and optimisations are reused unchanged. This project replaces only the GA36-MB-specific
display layer (Mali fbdev + `/dev/mali`) with an SDL2/KMSDRM window and GLES 2 context for Mesa Panfrost,
swaps the goodluckOS launcher for a PortMaster launcher, and packages everything as a PortMaster zip.

## Windows workflow (no WSL, no Linux PC, no Docker)
1. Create a free GitHub repository (public repos get free build minutes) and upload this folder
   (GitHub web "Add file > Upload files", or VS Code's Git integration).
2. **Actions > Build JASH GTA VCS PortMaster > Run workflow**. Choose `gcc` (reference build) first.
   The build compiles ~230 large generated files; expect roughly 1-4 hours (not measured).
3. Download the artifact `jashgtavcs-gcc` (7-Zip opens it). Inside is `jashgtavcs-gcc.zip`.
4. Prepare your game data (`docs/GAME-DATA.md`, `tools/windows/Prepare-GameData.ps1`).
5. Extract `jashgtavcs-gcc.zip` with 7-Zip onto the handheld's `ports` folder (SD card), copy your prepared
   game folder to `ports/jashgtavcs/game/`, then start **JASH GTA VCS** from the Ports menu.
6. If it fails, send `ports/jashgtavcs/log.txt`.

If the device rejects the `gcc` build because its glibc/libstdc++ is too old, run the workflow again with
`toolchain = zig` (targets glibc 2.31 with a static C++ runtime; less proven, see `docs/STATUS.md`).

## Layout
`patches/` my patches (applied after upstream's 19) - `build/` pinned upstream, patch script, CI, Zig route -
`portmaster/` the port template (launcher, config, gptokeyb) - `tools/windows/` game-data helper -
`licenses/`, `CREDITS.md` upstream notices.

## Controls
SDL GameController mapping from PortMaster (A/B/X/Y -> PSP Cross/Circle/Square/Triangle layout as upstream).
Select+Start quits (via gptokeyb). Select alone still reaches the game.

## Legal
No game data and no PSP firmware are included. You must supply your own US v1.03 UMD files.
Upstream MIT licences are preserved in `licenses/`; bundled FFmpeg-related libraries keep their own licences.
