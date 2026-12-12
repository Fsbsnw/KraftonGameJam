param([Parameter(Mandatory)][string]$Godot)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'MSVC x64 tools required' }
$dir = Join-Path $root 'native/bin'
New-Item -ItemType Directory -Force $dir | Out-Null
Push-Location $dir
try {
    & $Godot --headless --dump-gdextension-interface
    if ($LASTEXITCODE) { throw 'Header generation failed' }
    New-Item -ItemType Directory -Force .build | Out-Null
    & cmd.exe /d /c "call `"$vs\VC\Auxiliary\Build\vcvars64.bat`" && cl /nologo /std:c++20 /O2 /MT /EHsc /LD /I. /Fo.build\extension.obj ..\extension.cpp /link /OUT:knight.dll"
    if ($LASTEXITCODE) { throw 'Build failed' }
    @'
[configuration]
entry_symbol = "battle_init"
compatibility_minimum = "4.8"
reloadable = false

[libraries]
windows.x86_64 = "res://native/bin/knight.dll"
'@ | Set-Content -Encoding ascii knight.gdextension
} finally {
    Pop-Location
}
& $Godot --headless --path $root --import
if ($LASTEXITCODE) { throw 'Import failed' }
