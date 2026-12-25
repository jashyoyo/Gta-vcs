# Game data (you supply it)

Needed: **US v1.03 UMD, ULUS-10160**, from a disc you own.

1. Extract the ISO with 7-Zip (right-click > 7-Zip > Extract to...). You get a `PSP_GAME` folder.
2. Decrypt `PSP_GAME\SYSDIR\EBOOT.BIN` to an ELF. Upstream uses `pspdecrypt`
   (https://github.com/John-K/pspdecrypt - check its releases page for a Windows build).
   The decrypted file's SHA-256 must be `fee2e86c7fe457ab6da463d9fdc16f156a0900adcdaa2fd260206c11907c5d65`.
3. In PowerShell: `.\tools\windows\Prepare-GameData.ps1 -UmdRoot <folder with PSP_GAME> -DecryptedElf <elf> -Out <outfolder>`
   (right-click Start > Terminal; if scripts are blocked: `powershell -ExecutionPolicy Bypass -File ...`).
4. Copy the *contents* of `<outfolder>` (EBOOT.ELF and PSP_GAME) to `ports/jashgtavcs/game/` on the handheld.

The launcher re-checks the SHA-256 on first start and refuses other versions.
