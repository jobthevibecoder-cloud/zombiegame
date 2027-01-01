[CmdletBinding()]
param(
    [string]$Godot = "godot",
    [string]$Preset = "Windows Desktop",
    [string]$Output = "build/windows/SIREN_ZERO.exe"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

$GodotCommand = Get-Command $Godot -ErrorAction SilentlyContinue
if (-not $GodotCommand) {
    throw "Godot 4.8 executable was not found. Install the editor or set -Godot to its full path."
}

New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Output) | Out-Null
Write-Host "Validating project data..."
python tools/validate_project.py
python -m unittest discover -s tests -v

Write-Host "Exporting Windows Desktop. Godot 4.8 Windows export templates must already be installed."
& $GodotCommand.Source --headless --path . --export-release $Preset $Output
if ($LASTEXITCODE -ne 0) {
    throw "Godot export failed with exit code $LASTEXITCODE."
}

$Pck = [System.IO.Path]::ChangeExtension($Output, ".pck")
if (-not (Test-Path $Output)) { throw "Export did not produce the executable: $Output" }
if (-not (Test-Path $Pck)) { throw "Export did not produce the external game data package: $Pck" }
Write-Host "Export complete: $Output and $Pck"
