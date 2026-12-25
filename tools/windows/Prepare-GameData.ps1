<#
 Builds the "game" folder for JASH GTA VCS from YOUR OWN extracted UMD (US v1.03, ULUS-10160).
 Nothing is downloaded; nothing copyrighted is shipped with this project.

 Usage (PowerShell):
   .\Prepare-GameData.ps1 -UmdRoot "D:\vcs_extracted" -DecryptedElf "D:\EBOOT_decrypted.elf" -Out "D:\game"

 -UmdRoot       folder that contains PSP_GAME (extract the ISO with 7-Zip)
 -DecryptedElf  PSP_GAME\SYSDIR\EBOOT.BIN after decryption (e.g. with pspdecrypt)
 -Out           output folder; copy its content to ports/jashgtavcs/game/ on the handheld
#>
param(
  [Parameter(Mandatory=$true)][string]$UmdRoot,
  [Parameter(Mandatory=$true)][string]$DecryptedElf,
  [Parameter(Mandatory=$true)][string]$Out
)
$ErrorActionPreference = "Stop"
$expected = "fee2e86c7fe457ab6da463d9fdc16f156a0900adcdaa2fd260206c11907c5d65"
$pspGame = Join-Path $UmdRoot "PSP_GAME"
if (!(Test-Path (Join-Path $pspGame "PARAM.SFO"))) { throw "PSP_GAME\PARAM.SFO not found under $UmdRoot" }
$bytes = [System.IO.File]::ReadAllBytes($DecryptedElf)
if ($bytes.Length -lt 4 -or $bytes[0] -ne 0x7F -or $bytes[1] -ne 0x45 -or $bytes[2] -ne 0x4C -or $bytes[3] -ne 0x46) {
  throw "$DecryptedElf is not an ELF file (still encrypted?)."
}
$got = (Get-FileHash -Algorithm SHA256 $DecryptedElf).Hash.ToLowerInvariant()
if ($got -ne $expected) { throw "Wrong executable. Expected SHA-256 $expected, got $got. This port needs the US v1.03 UMD (ULUS-10160)." }
$dst = Join-Path $Out "PSP_GAME"
New-Item -ItemType Directory -Force $dst | Out-Null
Copy-Item -Recurse -Force (Join-Path $pspGame "USRDIR") $dst
foreach ($f in "PARAM.SFO","ICON0.PNG","ICON1.PMF","PIC1.PNG","SND0.AT3") {
  $p = Join-Path $pspGame $f
  if (Test-Path $p) { Copy-Item -Force $p $dst } else { Write-Warning "$f not found (optional)" }
}
Copy-Item -Force $DecryptedElf (Join-Path $Out "EBOOT.ELF")
Write-Host "OK. Game folder ready: $Out  (EBOOT.ELF verified, SHA-256 $got)"
