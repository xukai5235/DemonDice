param(
    [ValidateSet('debug','release')]
    [string]$Mode = 'debug',
    [string]$Godot = $env:GODOT_BIN
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Mode = $Mode.ToLowerInvariant()
if (-not $Godot) {
    $command = Get-Command godot -CommandType Application -ErrorAction SilentlyContinue
    if ($command) { $Godot = $command.Source }
    else {
        $paths = @('E:\Steam','D:\Steam','C:\Steam','F:\Steam','G:\Steam',"$([Environment]::GetFolderPath('ProgramFilesX86'))\Steam")
        foreach ($path in $paths) {
            $candidate = "$path\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { $Godot = $candidate; break }
        }
    }
}
if (-not $Godot) { throw 'Set GODOT_BIN to the Godot 4.8 executable path.' }
$config = Get-Content -LiteralPath (Join-Path $root 'project.godot') -Raw -Encoding UTF8
if ($config -notmatch '(?m)^config/version="(\d+\.\d+\.\d+(?:[-+][a-zA-Z0-9._+-]+)?)"\s*$') {
    throw 'Missing or invalid application version in project.godot'
}
$version = $Matches[1]
if ($config -notmatch '(?m)^config/name="([^"]+)"' -or $Matches[1].IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) {
    throw 'Invalid application name in project.godot'
}
$gameName = $Matches[1]
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$dir = Join-Path $root "builds/windows-x86_64/$version/$Mode/$stamp"
New-Item -ItemType Directory -Path $dir -ErrorAction Stop | Out-Null
$exe = Join-Path $dir "$gameName.exe"
$pack = Join-Path $dir "$gameName.pck"
$logs = Join-Path $root 'artifacts/logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
& $Godot --headless --path $root --import --log-file (Join-Path $logs 'import.log') | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Resource import failed. See artifacts/logs/import.log' }
$log = Join-Path $logs "export-$Mode-$stamp.log"
Write-Host "Exporting $gameName $version ($Mode) to $dir"
& $Godot --headless --path $root --log-file $log "--export-$Mode" 'Windows Desktop' $exe | Out-Host
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $exe -PathType Leaf) -or !(Test-Path -LiteralPath $pack -PathType Leaf)) {
    throw "Export incomplete. See $log"
}
$engineDir = Split-Path -Parent $Godot
foreach ($notice in @('LICENSE.txt','COPYRIGHT.txt')) {
    $source = Join-Path $engineDir $notice
    if (Test-Path -LiteralPath $source) {
        Copy-Item -LiteralPath $source -Destination (Join-Path $dir "Godot-$notice")
    }
}
Copy-Item -LiteralPath (Join-Path $root 'docs/PLAY.txt') -Destination $dir
Write-Host "Export complete. Keep the EXE and PCK together: $dir"
