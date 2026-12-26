# Windows CPU measurements for the deterministic compiler fixture.
param([Parameter(Mandatory)][string]$Script,[Parameter(Mandatory)][string]$Addon,
      [Parameter(Mandatory)][string]$Mode)
$ErrorActionPreference = 'Stop'
$exe = if ($env:LUA51) { $env:LUA51 } else { 'lua' }
$p = [Diagnostics.Process]::new()
$p.StartInfo.FileName = (Get-Command $exe -CommandType Application | Select-Object -First 1).Source
$p.StartInfo.UseShellExecute = $false
$p.StartInfo.CreateNoWindow = $true
$p.StartInfo.RedirectStandardInput = $true
$p.StartInfo.RedirectStandardOutput = $true
foreach ($value in @($Script,$Addon,$Mode,'measure')) { $p.StartInfo.ArgumentList.Add($value) }
try {
    if (-not $p.Start()) { throw 'Failed to start Lua 5.1' }
    $times = @()
    foreach ($phase in 'start','loaded','done') {
        if ($p.StandardOutput.ReadLine() -ne $phase) { throw "Lua fixture failed before $phase" }
        $p.Refresh()
        $times += $p.TotalProcessorTime.TotalMilliseconds
        $peak = $p.PeakWorkingSet64 / 1024
        $p.StandardInput.WriteLine('continue')
    }
    $data = $p.StandardOutput.ReadToEnd() | ConvertFrom-Json -AsHashtable
    $p.WaitForExit()
    if ($p.ExitCode -ne 0) { throw "Lua exited with $($p.ExitCode)" }
    $data.loadCpuMs = $times[1] - $times[0]
    $data.exerciseCpuMs = $times[2] - $times[1]
    $data.processPeakKiB = $peak
    ConvertTo-Json -InputObject $data -Compress
} finally {
    if ($p.Id -and -not $p.HasExited) { $p.Kill() }
    $p.Dispose()
}
