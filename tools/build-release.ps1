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
& git archive --format=tar -o $tar $sha game tools/engine_notices.gd docs/PLAY.txt docs/运行说明.txt docs/校园服务.md docs/日常体验.md docs/此刻沙河.md docs/物品与训练区.md docs/动作与碰撞.md THIRD-PARTY-NOTICES.md LICENSE
if ($LASTEXITCODE) {throw "Could not read revision"}
# The Windows tar build can decode UTF-8 paths with the system code page.
# Use the packaging interpreter for both archive formats, including Chinese filenames.
& python -X utf8 -c "import sys,tarfile; a=tarfile.open(sys.argv[1],encoding='utf-8',errors='strict'); a.extractall(sys.argv[2],filter='data'); a.close()" $tar $stage
if ($LASTEXITCODE) {throw "Failed to unpack revision"}
$src=Join-Path $stage 'game'
$project=Get-Content -LiteralPath "$src/project.godot" -Encoding utf8 -Raw
$campus=Get-Item -LiteralPath "$src/world/campus.bin"
if ($campus.Length -lt 1000000) {throw "Missing world data. Run git lfs pull for game/world/campus.bin."}
if ((Get-Item -LiteralPath "$src/cast/captured.dat").Length -lt 100000) {throw "Missing animation bank."}
if ((Get-Item -LiteralPath "$src/art/kit.dat").Length -lt 100000) {throw "Missing equipment meshes."}
if (!$project.Contains(('config/version="{0}"' -f $Version))) {throw "Commit version mismatch"}
$preset=Join-Path $src "export_presets.cfg"
[IO.File]::WriteAllText($preset, (Get-Content $preset -Encoding utf8 -Raw).Replace('../.tools/templates/windows_release_x86_64.exe',$template),[Text.UTF8Encoding]::new($false))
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
Copy-Item -LiteralPath "$stage/docs/运行说明.txt" -Destination $dest
$guide=Join-Path $dest "Guide"
$licenses=Join-Path $dest "Licenses"
New-Item -ItemType Directory -Force -Path $guide,$licenses | Out-Null
Get-ChildItem -LiteralPath "$stage/docs" -Filter "*.md" | Copy-Item -Destination $guide
Get-ChildItem -LiteralPath "$src/art/fonts" -Filter "*-OFL.txt" | Copy-Item -Destination $licenses
Invoke-ShaheBuildPass 'notices' "--script `"$stage/tools/engine_notices.gd`" -- `"$licenses/Godot.txt`""
[IO.File]::WriteAllText("$dest/Low.cmd", "@echo off`r`ncd /d `"%~dp0`"`r`nstart `"`" `"%~dp0Shahe.exe`" -- --low`r`n",[Text.Encoding]::ASCII)
[IO.File]::WriteAllText("$dest/VERSION.txt", "v$Version`r`n$sha`r`n",[Text.UTF8Encoding]::new($false))
foreach ($file in 'Shahe.exe','Shahe.pck') {
    if((Get-Item -LiteralPath "$dest/$file").Length -lt 1000000){throw "Invalid binary"}
}
Remove-Item -LiteralPath $tar
Write-Host "Built $Version ($sha) into $dest"

