<#
  Restores the original OpenAL32.dll saved by install.ps1.

  Usage:  double-click uninstall.cmd, or
          powershell -ExecutionPolicy Bypass -File uninstall.ps1 [-GameDir "D:\Games\Neverwinter Nights"]
#>
param([string]$GameDir)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$bin = Find-NwnBinDir $GameDir
Assert-GameClosed

$target = Join-Path $bin 'OpenAL32.dll'
$backup = Join-Path $bin 'OpenAL32.dll.original'
if (-not (Test-Path $backup)) {
    throw "No backup found at $backup. Use Steam's 'Verify integrity of game files' to restore the original instead."
}
Copy-Item $backup $target -Force
Remove-Item $backup
Write-Host "Restored original OpenAL32.dll ($((Get-Item $target).VersionInfo.FileVersion)) in $bin"
