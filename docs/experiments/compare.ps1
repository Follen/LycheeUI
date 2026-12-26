# Windows PowerShell 7, Lua 5.1, run from the source root. No client files are changed.
param(
    [string]$Baseline='dist/before-20103/LycheeUI',
    [ValidateRange(1,9)][int]$Rounds=5,
    [string]$Out='docs/experiments/20104',
    [switch]$Short
)
$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
$null=New-Item -ItemType Directory -Force -Path $Out
$baselineLock=Get-Content -LiteralPath (Join-Path $Baseline '.lock') -Raw | ConvertFrom-Json
if($baselineLock.loadVersion -ne 20103){throw 'Expected the 20103 baseline'}
node tests/verify_snapshot.mjs $Baseline
if(-not $Short){
    & "$PSScriptRoot/runtime.ps1" -Baseline $Baseline -PriorTimers $Baseline -Rounds $Rounds -Out $Out
    node docs/experiments/compiler-fixtures.mjs $Rounds
    & "$PSScriptRoot/compiler.ps1" -Rounds $Rounds
    node docs/experiments/first-view.mjs 21
    foreach($file in 'cpu.csv','heap.csv','first-view.csv','build.json') {
        Copy-Item -LiteralPath "dist/compile-experiment/$file" -Destination $Out -Force
    }
}
$fields=[ordered]@{
    startup='case,n,wall_ms,paused_KiB,kept_KiB,nodes'
    collections='case,n,us,paused_KiB,kept_KiB,nodes,selection,anchors,reads,formats,widths'
    burst='case,n,us,delta_KiB,kept_KiB'
    colors='case,n,wall_ms,paused_KiB'
}
foreach ($name in $fields.Keys) {
    $rows=[Collections.Generic.List[string]]::new()
    $rows.Add("round,build,"+$fields[$name])
    foreach($r in 1..$Rounds) {
        $order='before','after'
        if($r%2 -eq 0) { [array]::Reverse($order) }
        foreach($build in $order) {
            $path=if($build -eq 'before'){$Baseline}else{'.'}
            lua "docs/experiments/$name.lua" $path | ForEach-Object { $rows.Add("$r,$build,$_") }
        }
    }
    $rows | Set-Content -Encoding utf8 "$Out/$name.csv"
    Write-Host "$name measured"
}
$ticker=[Collections.Generic.List[string]]::new()
$ticker.Add('round,build,case,wall_ms,alarms,tickers,cancelled,calls,expired,paused_KiB,kept_KiB')
foreach($r in 1..$Rounds) {
    $order=$Baseline,'.'
    if($r%2 -eq 0) { [array]::Reverse($order) }
    foreach($path in $order) { lua docs/experiments/ticker.lua $path | ForEach-Object { $ticker.Add("$r,$_") } }
}
$ticker | Set-Content -Encoding utf8 "$Out/ticker.csv"
& "$PSScriptRoot/lifecycle.ps1" -Baseline $Baseline -Rounds $Rounds
Copy-Item -LiteralPath dist/lifecycle.csv -Destination "$Out/lifecycle.csv" -Force
& "$PSScriptRoot/lifecycle.ps1" -Baseline $Baseline -Rounds $Rounds -Natural
Copy-Item -LiteralPath dist/lifecycle-natural.csv -Destination "$Out/lifecycle-natural.csv" -Force
if (-not $Short) {
    & "$PSScriptRoot/hover.ps1" -Before $Baseline -Rounds $Rounds
    foreach($file in 'hover.csv','hover-cpu.csv') {
        Copy-Item -LiteralPath "dist/compile-experiment/$file" -Destination $Out -Force
    }
}
