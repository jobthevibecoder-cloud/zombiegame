[CmdletBinding()]
param(
    [string]$BuildDirectory = "build/windows",
    [string]$ReleaseDirectory = "dist",
    [string]$ArchiveName = "SIREN_ZERO_windows_x64.zip"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

$Executable = Join-Path $BuildDirectory "SIREN_ZERO.exe"
$DataPackage = Join-Path $BuildDirectory "SIREN_ZERO.pck"
if (-not (Test-Path $Executable)) { throw "Windows executable missing. Run tools/export_windows.ps1 first." }
if (-not (Test-Path $DataPackage)) { throw "External PCK missing. Check that embed_pck is disabled in the Windows export preset." }

$Stage = Join-Path $ReleaseDirectory "SIREN_ZERO"
if (Test-Path $Stage) { Remove-Item -Recurse -Force $Stage }
New-Item -ItemType Directory -Force -Path $Stage | Out-Null
Copy-Item $Executable -Destination $Stage
Copy-Item $DataPackage -Destination $Stage
@'
SIREN ZERO — Windows x64

INSTALL
1. Extract this folder to a location you control, such as C:\Games\SIREN_ZERO.
2. Keep SIREN_ZERO.exe and SIREN_ZERO.pck together in the same folder.
3. Double-click SIREN_ZERO.exe.

CONTROLS
W/A/S/D: Move     Mouse: Look     Shift: Sprint     Ctrl: Crouch
E: Interact       Left mouse: Melee attack
1: Food           2: Water       3: Medicine
Tab: Field journal    Esc: Pause

PERFORMANCE
Start with the Low profile and 1280x720 on older integrated graphics.

This archive contains the exported game runtime and PCK. The Godot editor and export templates are not required to play.
'@ | Set-Content -Encoding UTF8 (Join-Path $Stage "README.txt")

New-Item -ItemType Directory -Force -Path $ReleaseDirectory | Out-Null
$ArchivePath = Join-Path $ReleaseDirectory $ArchiveName
if (Test-Path $ArchivePath) { Remove-Item -Force $ArchivePath }
Compress-Archive -Path (Join-Path $Stage "*") -DestinationPath $ArchivePath -CompressionLevel Optimal
$Hash = (Get-FileHash $ArchivePath -Algorithm SHA256).Hash
Set-Content -Encoding ASCII ($ArchivePath + ".sha256") ($Hash + "  " + $ArchiveName)
Write-Host "Release package created: $ArchivePath"
Write-Host "SHA256: $Hash"
