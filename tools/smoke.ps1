param(
    [Parameter(Mandatory = $true)]
    [string]$Godot
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
& $Godot --headless --path $root --editor --import
if ($LASTEXITCODE -ne 0) { throw "Godot editor import failed: $LASTEXITCODE" }
& $Godot --headless --path $root --quit-after 5
if ($LASTEXITCODE -ne 0) { throw "Godot starter scene failed: $LASTEXITCODE" }