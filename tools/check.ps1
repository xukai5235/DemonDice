param(
    [string]$Godot = $env:GODOT_BIN,
    [switch]$Prototype
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Godot) {
    $command = Get-Command godot -CommandType Application -ErrorAction SilentlyContinue
    if ($command) { $Godot = $command.Source }
    else {
        foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
            $candidate = Join-Path $drive.Root 'Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe'
            if (Test-Path -LiteralPath $candidate) { $Godot = $candidate; break }
        }
    }
}
if (-not $Godot) { throw 'Set GODOT_BIN or pass -Godot with the Godot 4.8 executable path.' }
$logs = Join-Path $root 'artifacts/logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
& $Godot --headless --path $root --import --log-file (Join-Path $logs 'import.log') | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Resource import failed. See artifacts/logs/import.log' }

function Invoke-EngineCheck([string]$Name, [string]$Project, [string[]]$Options, [string]$Marker) {
    $log = Join-Path $logs "$Name.log"
    $output = & $Godot --headless --path $Project --log-file $log @Options 2>&1 | Out-String
    $code = $LASTEXITCODE
    Write-Host $output
    if ($code -ne 0 -or $output -match '(?m)^\s*(SCRIPT ERROR|ERROR|WARNING):' -or $output -notmatch $Marker) {
        throw "Failed $Name. See $log"
    }
}
foreach ($folder in 'app','assets','features','shared','content') {
    $files = Get-ChildItem -LiteralPath (Join-Path $root $folder) -Recurse -File -Include '*.tscn','*.gd','*.tres','*.gdshader'
    if ($files | Select-String -SimpleMatch 'res://prototypes/') { throw 'Prototype reference in production files' }
}
# The bootstrap test loads the configured main scene and drains audio before quitting.
Invoke-EngineCheck 'smoke' $root @('--script','res://tests/integration/smoke.gd','--quit-after','300') '(?s)Godot Engine v4\.8.*PASS bootstrap'
if ($Prototype) {
    Invoke-EngineCheck 'prototype' (Join-Path $root 'prototypes/v0_1') @('--script','res://verify.gd','--quit-after','600') 'checks complete, unfinished: 0'
}
Write-Host 'PASS all requested checks'
