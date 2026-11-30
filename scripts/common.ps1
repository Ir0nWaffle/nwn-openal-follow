# Shared helpers for install.ps1 / uninstall.ps1.

function Get-PeMachine([string]$Path) {
    $b = [IO.File]::ReadAllBytes($Path)
    $o = [BitConverter]::ToInt32($b, 60)
    switch ([BitConverter]::ToUInt16($b, $o + 4)) {
        0x8664 { 'x64' }
        0x014c { 'x86' }
        default { 'unknown' }
    }
}

function Test-NwnBinDir([string]$Dir) {
    return $Dir -and (Test-Path (Join-Path $Dir 'nwmain.exe')) -and (Test-Path (Join-Path $Dir 'OpenAL32.dll'))
}

function Get-SteamLibraries {
    $roots = @()
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        $p = Get-ItemProperty $key -ErrorAction SilentlyContinue
        if ($p.SteamPath) { $roots += $p.SteamPath }
        if ($p.InstallPath) { $roots += $p.InstallPath }
    }
    $libs = @()
    foreach ($root in ($roots | Select-Object -Unique)) {
        $libs += $root
        $vdf = Join-Path $root 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $libs += $m.Groups[1].Value -replace '\\\\', '\'
            }
        }
    }
    return $libs | Select-Object -Unique
}

function Find-NwnBinDir([string]$GameDir) {
    if ($GameDir) {
        foreach ($d in $GameDir, (Join-Path $GameDir 'bin\win32')) {
            if (Test-NwnBinDir $d) { return (Resolve-Path $d).Path }
        }
        throw "Could not find bin\win32\nwmain.exe under '$GameDir'."
    }
    $candidates = @()
    foreach ($lib in Get-SteamLibraries) {
        $candidates += Join-Path $lib 'steamapps\common\Neverwinter Nights\bin\win32'
    }
    $candidates += "${env:ProgramFiles(x86)}\GOG Galaxy\Games\Neverwinter Nights Enhanced Edition\bin\win32"
    $candidates += "C:\GOG Games\Neverwinter Nights Enhanced Edition\bin\win32"
    foreach ($d in $candidates) {
        if (Test-NwnBinDir $d) {
            Write-Host "Found Neverwinter Nights at $d"
            return $d
        }
    }
    throw "Could not find Neverwinter Nights: EE automatically. Run again with -GameDir `"<your game folder>`"."
}

function Assert-GameClosed {
    if (Get-Process nwmain* -ErrorAction SilentlyContinue) {
        throw "Neverwinter Nights is running. Close the game and try again."
    }
}
