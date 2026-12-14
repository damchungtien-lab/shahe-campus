# Record against the working Godot project. The project already contains
# the baked campus and the complete licensed models, sounds and fonts.
[CmdletBinding()]
param([string]$Engine='', [switch]$SkipRecord, [switch]$SkipMix, [switch]$Proof)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$env:PYTHONIOENCODING='utf-8'
$cache=Join-Path $root '.cache'
New-Item -ItemType Directory -Force -Path $cache | Out-Null
if (!$SkipRecord) {
    if (!$Engine){$Engine=Join-Path $root '.tools/Godot_v4.8-stable_win64_console.exe'}
    $Engine=(Resolve-Path -LiteralPath $Engine).Path
    $profile=Join-Path $cache 'film-profile'
    New-Item -ItemType Directory -Force -Path $profile | Out-Null
    $oldRoaming=$env:APPDATA
    $oldLocal=$env:LOCALAPPDATA
    try {
        $env:APPDATA=$profile
        $env:LOCALAPPDATA=$profile
        & python cinema/shots.py
        if ($LASTEXITCODE) {throw 'Unable to prepare shooting scripts.'}
        $import=Start-Process -FilePath $Engine -ArgumentList '--path game --headless --import' -RedirectStandardOutput "$cache/filmimport.log" -RedirectStandardError "$cache/filmimport.err" -WindowStyle Hidden -PassThru -Wait
        if ($import.ExitCode -ne 0) {throw 'Godot import failed.'}
        foreach ($name in 'negativeA','negativeB','angles') {
            $job=(Join-Path $cache ($name+'.json')).Replace('\','/')
            $log=Join-Path $cache ($name+'.log')
            $err=Join-Path $cache ($name+'.err')
            $options='--path game --audio-driver Dummy --fixed-fps 48 --resolution 2560x1440 --disable-vsync --quit-after 40000 -- --profile film_'+$name+' --clean --playtest "'+$job+'"'
            $pr=Start-Process -FilePath $Engine -ArgumentList $options -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $err -Wait -PassThru
            Get-Content -LiteralPath $log -Last 6
            if ($pr.ExitCode -ne 0 -or !(Select-String -Path $log -Pattern 'TAKES .*write errors 0' -Quiet)) {
                Get-Content -LiteralPath $err -Last 12
                throw "Failed to record $name"
            }
        }
    } finally {
        $env:APPDATA=$oldRoaming
        $env:LOCALAPPDATA=$oldLocal
    }
}
if (!$SkipMix) {
    & python cinema/music.py
    if ($LASTEXITCODE) {throw 'Music rendering failed.'}
}
if ($Proof) {
    & python cinema/edit.py --proof
    if ($LASTEXITCODE) {throw 'Invalid negatives.'}
} else {
    & python cinema/edit.py
    if ($LASTEXITCODE) {throw 'Movie encoding failed.'}
    & python cinema/check.py
    if ($LASTEXITCODE) {throw 'Movie verification failed.'}
}
