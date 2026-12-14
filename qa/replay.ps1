[CmdletBinding()]
param([switch]$Connected, [switch]$MobilityOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$exe = (Resolve-Path (Join-Path $root 'build/WindLetters/Shahe.exe')).Path
$id = [guid]::NewGuid().ToString('N').Substring(0,10)
$output = New-Item -ItemType Directory -Path (Join-Path $root "build/qa/replay_$id") -Force
$cases = @('mobility')
if (!$MobilityOnly) {
    $cases += @('journey','campuslife')
    if ($Connected) { $cases += @('connected','restore','services') }
}
foreach ($case in $cases) {
    $profile = if ($case -eq 'restore') { 'connected' } else { $case }
    $extra = if ($case -in @('connected','services')) { '--menu' } elseif ($case -eq 'restore') { '--resume' } else { '' }
    $job = Join-Path $output.FullName "$case.json"
    $log = Join-Path $output.FullName "$case.log"
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "$case.json") -Destination $job
    $options = "--log-file `"$log`" --resolution 1600x900 -- --profile ${id}_$profile --playtest `"$job`" --monitor-audio $extra"
    $process = Start-Process -FilePath $exe -ArgumentList $options -WorkingDirectory $root -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0 -or !(Test-Path -LiteralPath "$job.result.json")) { throw "Failed $case. See $log" }
    $rows = Get-Content -LiteralPath "$job.result.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $steps = Get-Content -LiteralPath $job -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($rows.Count -ne $steps.Count -or @($rows | Where-Object { !$_.ok }).Count) { throw "Unexpected results. See $log" }
    Write-Output "$case passed ($($rows.Count) phases)"
}
Write-Output $output.FullName
