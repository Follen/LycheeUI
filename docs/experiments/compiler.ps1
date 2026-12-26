param([ValidateRange(1,15)][int]$Rounds = 5)
$ErrorActionPreference = 'Stop'
$lua = (Get-Command lua -CommandType Application | Select-Object -First 1).Source
$work = Join-Path (Get-Location) 'dist/compile-experiment'
$scriptPath = (Resolve-Path 'docs/experiments/compiler.lua').Path
function Measure-CompiledConsumer([string]$Scenario, [string]$Mode, [int]$Round) {
    $p = [System.Diagnostics.Process]::new()
    $p.StartInfo.FileName = $lua
    $p.StartInfo.WorkingDirectory = (Get-Location).Path
    $p.StartInfo.UseShellExecute = $false
    $p.StartInfo.CreateNoWindow = $true
    $p.StartInfo.RedirectStandardInput = $true
    $p.StartInfo.RedirectStandardOutput = $true
    foreach ($value in @($scriptPath, $Scenario, $Mode, 'cpu')) { $p.StartInfo.ArgumentList.Add($value) }
    try {
        if (-not $p.Start()) { throw 'Failed to run Lua' }
        while ($null -ne ($line = $p.StandardOutput.ReadLine())) {
            if ($line -notmatch '^BEGIN\s+(\S+)\s+(\d+)$') { continue }
            $label = $Matches[1]
            $count = [long]$Matches[2]
            $p.Refresh()
            $start = $p.TotalProcessorTime
            $p.StandardInput.WriteLine('go')
            if ($p.StandardOutput.ReadLine() -ne 'END') { throw "Failed trial $label" }
            $p.Refresh()
            $ms = ($p.TotalProcessorTime - $start).TotalMilliseconds
            $p.StandardInput.WriteLine('ok')
            [pscustomobject]@{scenario=$Scenario; mode=$Mode; round=$Round; phase=$label; calls=$count;
                cpu_ms=$ms; us_per_call=[math]::Round(1000*$ms/$count,4)}
        }
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { throw "Lua exited with $($p.ExitCode)" }
    } finally {
        if ($p.Id -and -not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
        $p.Dispose()
    }
}
$memory = foreach ($scenario in 'tiny','medium','repeat','unique') {
    foreach ($mode in 'dynamic','static') {
        $lines = & $lua $scriptPath $scenario $mode heap
        if ($LASTEXITCODE) { throw "Heap trial failed $scenario $mode" }
        foreach ($line in $lines) {
            $parts = $line -split "\s+"
            if ($parts[0] -eq 'heap') {
                [pscustomobject]@{scenario=$scenario; mode=$mode; phase=$parts[1]; calls=$parts[2];
                    paused_KiB=$parts[3]; retained_KiB=$parts[4]; nodes=$parts[5]}
            } else { Write-Host $scenario $mode $line }
        }
    }
}
$memory | Export-Csv -NoTypeInformation -Encoding utf8 (Join-Path $work 'heap.csv')
$samples = for ($round=1; $round -le $Rounds; $round++) {
    foreach ($scenario in 'tiny','medium','repeat','unique') {
        $order = if ($round % 2) { 'dynamic','static' } else { 'static','dynamic' }
        foreach ($mode in $order) { Measure-CompiledConsumer $scenario $mode $round }
    }
    Write-Host "CPU round $round complete"
}
$samples | Export-Csv -NoTypeInformation -Encoding utf8 (Join-Path $work 'cpu.csv')
