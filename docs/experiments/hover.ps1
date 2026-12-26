param([string]$Before = "",[int]$Rounds = 5)
$ErrorActionPreference = 'Stop'
$lua = (Get-Command lua -CommandType Application | Select-Object -First 1).Source
$cases = [ordered]@{}
if ($Before) { $cases['before'] = $Before }
$cases['after'] = '.'
$out = Join-Path (Get-Location) 'dist/compile-experiment'
$points = [Collections.Generic.List[string]]::new()
$points.Add('build,mode,round,case,phase,calls,wall_us,paused_KiB,retained_KiB,nodes')
$cpu = [Collections.Generic.List[string]]::new()
$cpu.Add('build,mode,round,case,phase,calls,cpu_ms,us_per_call')
function Measure-LycheeHover([string]$Build,[string]$Mode,[int]$Round) {
    $path = $cases[$Build]
    $sheet = if ($Build -eq 'before') { Join-Path $path 'Styles.lua' } else { Join-Path $out 'unique/static/StyleBench/Generated/Styles.lua' }
    $p = [System.Diagnostics.Process]::new()
    $p.StartInfo.FileName = $lua
    $p.StartInfo.WorkingDirectory = (Get-Location).Path
    $p.StartInfo.UseShellExecute = $false
    $p.StartInfo.CreateNoWindow = $true
    $p.StartInfo.RedirectStandardInput = $true
    $p.StartInfo.RedirectStandardOutput = $true
    foreach ($value in @("docs/experiments/hover.lua",$path,$Mode,$sheet,'cpu')) { $p.StartInfo.ArgumentList.Add($value) }
    try {
        if (-not $p.Start()) { throw 'Lua start failed' }
        while ($null -ne ($line=$p.StandardOutput.ReadLine())) {
            if ($line -notmatch '^BEGIN\s+(\S+)\s+(\S+)\s+(\d+)$') {
                $points.Add("$Build,$Mode,$Round,$line")
                continue
            }
            $case = $Matches[1]
            $phase = $Matches[2]
            $n = [int]$Matches[3]
            $p.Refresh()
            $start = $p.TotalProcessorTime
            $p.StandardInput.WriteLine('go')
            if ($p.StandardOutput.ReadLine() -ne "END") { throw "Failed hover $case" }
            $p.Refresh()
            $ms = ($p.TotalProcessorTime-$start).TotalMilliseconds
            $p.StandardInput.WriteLine('ok')
            $us = [math]::Round(1000*$ms/$n,4)
            $cpu.Add("$Build,$Mode,$Round,$case,$phase,$n,$ms,$us")
        }
        $p.WaitForExit()
        if ($p.ExitCode) { throw "Lua failed for $Build $Mode" }
    } finally {
        if ($p.Id -and -not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
        $p.Dispose()
    }
}
foreach ($round in 1..$Rounds) {
    $order = @($cases.Keys)
    if ($round%2 -eq 0) { [array]::Reverse($order) }
    $modes = if ($round%2) { 'dynamic','static' } else { 'static','dynamic' }
    foreach ($mode in $modes) {
        foreach ($build in $order) { Measure-LycheeHover $build $mode $round }
    }
    Write-Host "Round $round"
}
$points | Set-Content -Encoding utf8 "$out/hover.csv"
$cpu | Set-Content -Encoding utf8 "$out/hover-cpu.csv"
