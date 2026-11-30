<#
  Installs the patched OpenAL32.dll into Neverwinter Nights: Enhanced Edition.
  Backs up the game's original OpenAL32.dll as OpenAL32.dll.original (once).

  Usage:  double-click install.cmd, or
          powershell -ExecutionPolicy Bypass -File install.ps1 [-GameDir "D:\Games\Neverwinter Nights"]
  -GameDir may be the game folder or its bin\win32 folder.
#>
param([string]$GameDir)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$bin = Find-NwnBinDir $GameDir
$new = Join-Path $PSScriptRoot 'OpenAL32.dll'
if (-not (Test-Path $new)) { throw "OpenAL32.dll not found next to this script ($PSScriptRoot)." }
if ((Get-PeMachine $new) -ne 'x64') { throw "The OpenAL32.dll next to this script is not 64-bit." }
Assert-GameClosed

$target = Join-Path $bin 'OpenAL32.dll'
$backup = Join-Path $bin 'OpenAL32.dll.original'
if (-not (Test-Path $backup)) {
    Copy-Item $target $backup
    Write-Host "Backed up original to $backup"
} else {
    Write-Host "Backup already exists: $backup (left unchanged)"
}
Copy-Item $new $target -Force
Write-Host "Installed patched OpenAL32.dll ($((Get-Item $target).VersionInfo.FileVersion)) into $bin"
Write-Host "Undo any time with uninstall.cmd. A Steam update or 'Verify integrity of game files' also restores the original."
