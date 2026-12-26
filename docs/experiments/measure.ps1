# Windows / PowerShell 7, run from the repository root. Only Lua is timed.
param(
    [Parameter(Mandatory)][string]$Baseline,
    [string]$Candidate = ".",
    [ValidateRange(1,9)][int]$Rounds = 3
)
$ErrorActionPreference = 'Stop'
$lua = (Get-Command lua -CommandType Application | Select-Object -First 1).Source
$scriptPath = (Resolve-Path 'docs/experiments/scenarios.lua').Path
function Measure-LycheeRuntime([string]$Directory,[int]$Round) {
    $p = [System.Diagnostics.Process]::new()
    $p.StartInfo.FileName = $lua
    $p.StartInfo.WorkingDirectory = (Get-Location).Path
    $p.StartInfo.UseShellExecute = $false
    $p.StartInfo.CreateNoWindow = $true
    $p.StartInfo.RedirectStandardInput = $true
    $p.StartInfo.RedirectStandardOutput = $true
    $p.StartInfo.ArgumentList.Add($scriptPath)
    $p.StartInfo.ArgumentList.Add((Resolve-Path -LiteralPath $Directory).Path)
    $p.StartInfo.ArgumentList.Add('--cpu')
    try {
        if (-not $p.Start()) { throw 'Failed to run Lua' }
        $version = $null
        $build = $null
        while ($null -ne ($line = $p.StandardOutput.ReadLine())) {
            if ($line -match '^Version\s+(\S+)\s+build\s+(\d+)') { $version = $Matches[1]; $build = $Matches[2] }
            if ($line -notmatch '^BEGIN\s+(\S+)\s+(\d+)$') { continue }
            $label = $Matches[1]
            $count = [long]$Matches[2]
            $p.Refresh()
            $start = $p.TotalProcessorTime
            $p.StandardInput.WriteLine('go')
            if ($p.StandardOutput.ReadLine() -ne 'END') { throw "Failed trial $label" }
            $p.Refresh()
            $elapsed = ($p.TotalProcessorTime - $start).TotalMilliseconds
            $p.StandardInput.WriteLine('ok')
            [pscustomobject]@{
                version=$version
                build=$build
                round=$Round
                case=$label
                calls=$count
                cpu_ms=$elapsed
                us_per_call=[math]::Round(1000*$elapsed/$count,4)
            }
        }
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { throw "Lua exited with $($p.ExitCode)" }
    } finally {
        if ($p.Id -and -not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
        $p.Dispose()
    }
}
for ($round=1; $round -le $Rounds; $round++) {
    if ($round % 2) {
        Measure-LycheeRuntime $Baseline $round
        Measure-LycheeRuntime $Candidate $round
    } else {
        Measure-LycheeRuntime $Candidate $round
        Measure-LycheeRuntime $Baseline $round
    }
}
