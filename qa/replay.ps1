[CmdletBinding()]
param([switch]$Connected, [switch]$MobilityOnly, [switch]$Interiors, [switch]$DailyLife)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$exe = (Resolve-Path (Join-Path $root 'build/WindLetters/Shahe.exe')).Path
$id = [guid]::NewGuid().ToString('N').Substring(0,10)
$output = New-Item -ItemType Directory -Path (Join-Path $root "build/qa/replay_$id") -Force
$cases = @('mobility')
if (!$MobilityOnly) {
    $cases += @('journey','campuslife')
    if ($Interiors) {
        $cases += @('map-buildings','pool','library','halls')
        Push-Location -LiteralPath $root
        try {
            New-Item -ItemType Directory -Force -Path '.cache' | Out-Null
            python -X utf8 qa/halls.py
            if ($LASTEXITCODE -ne 0) { throw 'Could not prepare hall tests' }
        } finally { Pop-Location }
    }
    if ($Connected) { $cases += @('connected','restore','services') }
}
if ($DailyLife) { $cases = @('commute','rain_day','water_stops','day_reload') }
foreach ($case in $cases) {
    $profile = if ($case -eq 'restore') { 'connected' } elseif ($case -eq 'day_reload') { 'water_stops' } else { $case }
    $extra = if ($case -in @('connected','services')) { '--menu' } elseif ($case -in @('restore','day_reload')) { '--resume' } else { '' }
    $job = Join-Path $output.FullName "$case.json"
    $log = Join-Path $output.FullName "$case.log"
    $interiorCase = $case -in @('map-buildings','pool','library','halls')
    if ($case -eq 'halls') {
        $rows = Get-Content -LiteralPath (Join-Path $root '.cache/halls.json') -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($row in $rows) { $row.PSObject.Properties.Remove('path') }
        [IO.File]::WriteAllText($job, ($rows | ConvertTo-Json -Depth 12), [Text.UTF8Encoding]::new($false))
    } else {
        $base = if ($interiorCase) { Join-Path $PSScriptRoot 'tests' } else { $PSScriptRoot }
        Copy-Item -LiteralPath (Join-Path $base "$case.json") -Destination $job
    }
    $timing = if ($interiorCase -or $DailyLife) { '--fixed-fps 30' } else { '' }
    $options = "--log-file `"$log`" --resolution 1600x900 $timing -- --profile ${id}_$profile --playtest `"$job`" --monitor-audio $extra"
    $process = Start-Process -FilePath $exe -ArgumentList $options -WorkingDirectory $root -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0 -or !(Test-Path -LiteralPath "$job.result.json")) { throw "Failed $case. See $log" }
    $rows = Get-Content -LiteralPath "$job.result.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $steps = Get-Content -LiteralPath $job -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($rows.Count -ne $steps.Count -or @($rows | Where-Object { !$_.ok }).Count) { throw "Unexpected results. See $log" }
    Write-Output "$case passed ($($rows.Count) phases)"
}
Write-Output $output.FullName
