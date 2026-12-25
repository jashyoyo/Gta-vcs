# Building

## A. GitHub Actions (recommended on Windows; nothing to install)
See README. Inputs: `toolchain` gcc|zig, `gen_opt` 3|2|1 (lower = faster build, slower game), `pgo` use|off (gcc only).
Free runners have 4 cores / 16 GB; the job limit is 6 h. If a run times out, use `gen_opt = 2`.

## B. Windows-native cross compile with Zig (investigated, not packaged)
Zig runs on Windows and cross-compiles to 32-bit ARM Linux without WSL. In the Linux sandbox it configured and
compiled the sources (see STATUS). To try it locally you need Zig, CMake, Ninja, Git for Windows and 7-Zip, then
repeat what `build/ci/build-port.sh zig` does: create `zig-cc`/`zig-c++`/`zig-ar`/`zig-ranlib` wrappers (`.cmd`), generate
link stubs from `build/zig/stubs`, run `build/apply-patches.sh` under Git Bash, configure with
`build/zig/toolchain-zig-armhf.cmake` and build target `VCSNative`. No Windows script is provided because it could not be tested.
