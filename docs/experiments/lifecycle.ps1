param([string]$Baseline='dist/before-100x/LycheeUI',[string]$Candidate='.',[int]$Rounds=5,[switch]$Natural)
$mode=if($Natural){'natural'}else{'lifecycle'}
$destination=if($Natural){'dist/lifecycle-natural.csv'}else{'dist/lifecycle.csv'}
$ErrorActionPreference='Stop'
$lua=(Get-Command lua -CommandType Application | Select-Object -First 1).Source
$rows=[Collections.Generic.List[string]]::new()
$rows.Add('round,build,phase,wall_ms,sampled_KiB,kept_KiB,nodes,process_cpu_ms,peak_working_set_KiB')
foreach ($round in 1..$Rounds) {
    $order=@('before','after')
    if ($round%2 -eq 0) { [array]::Reverse($order) }
    foreach ($build in $order) {
        $path=if ($build -eq 'before') {$Baseline} else {$Candidate}
        $p=[Diagnostics.Process]::new()
        $p.StartInfo.FileName=$lua
        $p.StartInfo.UseShellExecute=$false
        $p.StartInfo.CreateNoWindow=$true
        $p.StartInfo.RedirectStandardOutput=$true
        foreach ($v in @('docs/experiments/frames.lua',$path,'1',$mode)) { $p.StartInfo.ArgumentList.Add($v) }
        try {
            if (-not $p.Start()) {throw 'Lua failed to start'}
            $peak=0
            while ($null -ne ($line=$p.StandardOutput.ReadLine())) {
                $p.Refresh()
                if (-not $p.HasExited) { $peak=[Math]::Max([long]$peak,[long]$p.PeakWorkingSet64) }
                $rows.Add("$round,$build,$line,,")
            }
            $p.WaitForExit()
            if ($p.ExitCode -or -not $peak) {throw 'Measurement failed'}
            $rows.Add("$round,$build,total,,,,,$($p.TotalProcessorTime.TotalMilliseconds),$($peak/1024)")
        } finally { $p.Dispose() }
    }
}
$rows | Set-Content -Encoding utf8 $destination
