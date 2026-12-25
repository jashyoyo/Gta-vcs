#!/bin/bash
# JASH GTA VCS PORTMASTER - launcher (RK3326 handhelds: R36S, G80CA clone; dArkOS4Clones first)
XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/jashgtavcs"
cd "$GAMEDIR" || exit 1
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1

msg() { echo "$*"; command -v pm_message >/dev/null 2>&1 && pm_message "$*"; sleep 6; }
EXPECTED_SHA=fee2e86c7fe457ab6da463d9fdc16f156a0900adcdaa2fd260206c11907c5d65

echo "== JASH GTA VCS PORTMASTER =="; uname -a; echo "CFW: $CFW_NAME  device: $DEVICE_NAME"

# 1. game data (never shipped with the port)
if [ ! -f game/EBOOT.ELF ] || [ ! -d game/PSP_GAME/USRDIR ]; then
  msg "Game files missing. Read ports/jashgtavcs/game/README.txt"; exit 1
fi
if [ ! -f .elf_verified ] || [ game/EBOOT.ELF -nt .elf_verified ]; then
  got=$(sha256sum game/EBOOT.ELF | cut -d' ' -f1)
  if [ "$got" != "$EXPECTED_SHA" ]; then
    msg "game/EBOOT.ELF is not the decrypted US v1.03 (ULUS-10160) executable."; exit 1
  fi
  touch .elf_verified
fi

# 2. 32-bit ARM userland (the recompiled game is an ARMv7 hard-float executable; the RK3326 CPU runs it in AArch32)
LOADER=""
for l in /lib/ld-linux-armhf.so.3 /lib/arm-linux-gnueabihf/ld-linux-armhf.so.3 /usr/lib/arm-linux-gnueabihf/ld-linux-armhf.so.3; do
  [ -e "$l" ] && LOADER="$l" && break
done
if [ -z "$LOADER" ]; then msg "No 32-bit (armhf) userland on this system - cannot run this port."; exit 1; fi
chmod +x ./VCSNative
LIBPATH="$GAMEDIR/libs.armhf:${LD_LIBRARY_PATH}"
PROBLEMS=$(LD_TRACE_LOADED_OBJECTS=1 "$LOADER" --library-path "$LIBPATH" ./VCSNative 2>&1 | grep -E "not found|version .* not found|cannot")
if [ -n "$PROBLEMS" ]; then
  echo "$PROBLEMS"
  msg "Missing 32-bit libraries (see log.txt in ports/jashgtavcs). First: $(echo "$PROBLEMS" | head -1 | tr -s ' \t' ' ')"; exit 1
fi

# 3. environment
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-kmsdrm}"
export PSPRECOMP_CONFIG="$GAMEDIR/config/VCSNative.ini"
export VCS_SMOOTH_CLOCK=1          # steadier frame pacing (inherited from the GA36-MB tuning)
export VCS_GLES_MIN_PIXELS=8
export VCS_FPS_CAP=${VCS_FPS_CAP:-30}
export VCS_STICK_SCALE=${VCS_STICK_SCALE:-1.0}
export VCS_STICK_DEADZONE=${VCS_STICK_DEADZONE:-0.20}
unset LD_PRELOAD

# 4. exit hotkey: Select+Start (gptokeyb only provides the quit combo; the game reads the pad itself through SDL)
$ESUDO chmod 666 /dev/tty1 /dev/uinput 2>/dev/null
$GPTOKEYB "VCSNative" -c "$GAMEDIR/jashgtavcs.gptk" &
sleep 0.5

# 5. run
LD_LIBRARY_PATH="$LIBPATH" ./VCSNative game/EBOOT.ELF game "$@"

# 6. cleanup
if command -v pm_finish >/dev/null 2>&1; then pm_finish
else
  $ESUDO kill -9 $(pidof gptokeyb) 2>/dev/null
  $ESUDO systemctl restart oga_events & 
  printf "\033c" > /dev/tty0
fi
