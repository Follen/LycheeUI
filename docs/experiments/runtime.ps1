param(
    [Parameter(Mandatory)][string]$Baseline,
    [string]$PriorTimers,
    [ValidateRange(1,9)][int]$Rounds = 5,
    [string]$Out = "dist/runtime-experiment"
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$null = New-Item -ItemType Directory -Path $Out -Force
$lua = (Get-Command lua -CommandType Application | Select-Object -First 1).Source
$cases = [ordered]@{ baseline = $Baseline; candidate = "." }
foreach ($name in $cases.Keys) {
    $path = $cases[$name]
    & $lua docs/experiments/scenarios.lua $path | Set-Content -Encoding utf8 "$Out/$name.txt"
    & $lua docs/experiments/profile.lua $path | Set-Content -Encoding utf8 "$Out/$name-profile.txt"
    Write-Host "$name memory and profile done"
}
& "$PSScriptRoot/measure.ps1" -Baseline $Baseline -Candidate . -Rounds $Rounds |
    Export-Csv -NoTypeInformation -Encoding utf8 "$Out/process-cpu.csv"
Write-Host "CPU done"
$timers = [ordered]@{ candidate = "." }
if ($PriorTimers) { $timers["prior"] = $PriorTimers }
$frameRows = [Collections.Generic.List[string]]::new()
$timerRows = [Collections.Generic.List[string]]::new()
$glowRows = [Collections.Generic.List[string]]::new()
$timerRows.Add("version,round,phase,repeats,wall_ms,paused_KiB,retained_KiB,arms,paints,sorts,nodes")
$glowRows.Add("round,phase,instances,batches,wall_ms,paused_KiB,retained_KiB,frames,textures,groups,animations,on_update,load_KiB")
foreach ($round in 1..$Rounds) {
    $order = @($cases.Keys)
    if ($round % 2 -eq 0) { [array]::Reverse($order) }
    foreach ($name in $order) {
        $rows = & $lua docs/experiments/frames.lua $cases[$name] 1
        if ($frameRows.Count -eq 0) { $frameRows.Add($rows[0]) }
        foreach ($line in ($rows | Select-Object -Skip 1)) {
            $frameRows.Add(($line -replace '^(\d+,\w+,)1,',('${1}' + $round + ',')))
        }
    }
    $order = @($timers.Keys)
    if ($round % 2 -eq 0) { [array]::Reverse($order) }
    foreach ($name in $order) {
        & $lua docs/experiments/timers.lua $timers[$name] | ForEach-Object { $timerRows.Add("$name,$round,$_") }
    }
    & $lua docs/experiments/glow.lua . 0 lean | ForEach-Object { $glowRows.Add("$round,$_") }
    foreach ($count in 0,1,40,100) {
        & $lua docs/experiments/glow.lua . $count | ForEach-Object { $glowRows.Add("$round,$_") }
    }
    Write-Host "Frame, timer and glow round $round done"
}
$frameRows | Set-Content -Encoding utf8 "$Out/frames.csv"
$timerRows | Set-Content -Encoding utf8 "$Out/timers.csv"
$glowRows | Set-Content -Encoding utf8 "$Out/glow.csv"
