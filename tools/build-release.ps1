# Produce a clean Windows build from an exact tracked revision, without
# touching an artist's in-progress stage, settings, .godot cache or saves.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Version,[string]$Ref="HEAD")
$ErrorActionPreference="Stop"
if ($Version -notmatch '^\d+\.\d+\.\d+$') {throw "Expected a numeric version"}
$root=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $root
$sha=(& git rev-parse --verify "$Ref^{commit}").Trim()
if ($LASTEXITCODE -ne 0 -or $sha.Length -ne 40) {throw "Revision not found"}
$stage=Join-Path $root ".cache/dist/$Version-$($sha.Substring(0,9))"
$dest=Join-Path $root "build/WindLetters-$Version"
New-Item -ItemType Directory -Force -Path $stage,$dest | Out-Null
$g=(Resolve-Path ".tools/Godot_v4.8-stable_win64_console.exe").Path
$template=(Resolve-Path ".tools/templates/windows_release_x86_64.exe").Path.Replace('\','/')
$tar=Join-Path $stage 'tracked.tar'
& git archive --format=tar -o $tar $sha game docs/PLAY.txt THIRD-PARTY-NOTICES.md LICENSE
if ($LASTEXITCODE) {throw "Could not read revision"}
& tar.exe -xf $tar -C $stage
if ($LASTEXITCODE) {throw "Failed to unpack revision"}
$src=Join-Path $stage 'game'
$project=Get-Content -LiteralPath "$src/project.godot" -Raw
if (!$project.Contains(('config/version="{0}"' -f $Version))) {throw "Commit version mismatch"}
$preset=Join-Path $src "export_presets.cfg"
[IO.File]::WriteAllText($preset, (Get-Content $preset -Raw).Replace('../.tools/templates/windows_release_x86_64.exe',$template),[Text.UTF8Encoding]::new($false))
$env:APPDATA=Join-Path $stage 'testprofile'
$env:LOCALAPPDATA=$env:APPDATA
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
function Invoke-ShaheBuildPass([string]$Name,[string]$ArgsText) {
    $file=Join-Path $stage $Name
    $job=Start-Process -FilePath $g -ArgumentList "--path `"$src`" --headless $ArgsText" -RedirectStandardOutput "$file.log" -RedirectStandardError "$file.err" -WindowStyle Hidden -Wait -PassThru
    if($job.ExitCode -ne 0 -or (Select-String -LiteralPath "$file.err" -Pattern 'SCRIPT ERROR|Failed to load|Parse Error|Shader error|ERROR: (?!Failed to read the root certificate store)' -Quiet)){
        Get-Content "$file.err" -First 30
        throw "Godot $Name failed"
    }
}
Invoke-ShaheBuildPass 'import' '--import'
Invoke-ShaheBuildPass 'export' "--export-release `"Windows Desktop`" `"$dest/Shahe.exe`""
foreach ($item in 'LICENSE','THIRD-PARTY-NOTICES.md') {Copy-Item -LiteralPath (Join-Path $stage $item) -Destination $dest}
Copy-Item -LiteralPath "$stage/docs/PLAY.txt" -Destination "$dest/README.txt"
[IO.File]::WriteAllText("$dest/VERSION.txt", "v$Version`r`n$sha`r`n",[Text.UTF8Encoding]::new($false))
foreach ($file in 'Shahe.exe','Shahe.pck') {
    if((Get-Item -LiteralPath "$dest/$file").Length -lt 1000000){throw "Invalid binary"}
}
Remove-Item -LiteralPath $tar
Write-Host "Built $Version ($sha) into $dest"

