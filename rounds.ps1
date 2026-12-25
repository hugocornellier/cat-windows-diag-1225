param($lib,$mode)
$exe=(Resolve-Path fl/example/build/windows/x64/runner/Debug/flutter_litert_example.exe).Path
$dumps="$PWD\dumps"; New-Item -ItemType Directory -Force $dumps | Out-Null
$k='HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\flutter_litert_example.exe'
New-Item -Path $k -Force | Out-Null
New-ItemProperty $k DumpFolder -Value $dumps -PropertyType ExpandString -Force | Out-Null
New-ItemProperty $k DumpType -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty $k DumpCount -Value 6 -PropertyType DWord -Force | Out-Null
$log="$PWD\p.log"
function Start-Probe($n) {
  Remove-Item $log -ErrorAction Ignore
  $env:PROBE_LOG=$log; $env:PROBE_GPU_ISOLATES="$n"
  $p=Start-Process $exe -PassThru -RedirectStandardError err.txt -RedirectStandardOutput out.txt; $null=$p.Handle; $p
}
function Wait-Log($p,$pattern,$sec) {
  $end=(Get-Date).AddSeconds($sec)
  while ((Get-Date) -lt $end) {
    if ((Get-Content $log -ErrorAction Ignore) -match $pattern) { return 'seen' }
    if ($p.HasExited) { return 'exited' }
    Start-Sleep -Milliseconds 50
  }
  'timeout'
}
$load=@()
if ($mode -eq 'load') { 1..8 | % { $load += Start-Process pwsh -PassThru -ArgumentList '-NoProfile','-Command','while($true){}' } }
$bad=0; $n=0; $stop=(Get-Date).AddMinutes(20)
while ($n -lt 60 -and (Get-Date) -lt $stop) {
  $n++; $cut=''
  if ($mode -eq 'cut') {
    $p=Start-Probe 100
    $s=Wait-Log $p ' GPU$' 180
    $ms=Get-Random -Maximum 9000; Start-Sleep -Milliseconds $ms
    $cut="cut($s,${ms}ms,at=$(@(Get-Content $log -ErrorAction Ignore)[-1]),alive=$(-not $p.HasExited)) "
    if (-not $p.HasExited) { taskkill /F /T /PID $p.Id | Out-Null; $p.WaitForExit() }
  }
  $p=Start-Probe 3
  $s=Wait-Log $p ' (DONE|ERROR)' 300
  $c='-'; if ($p.HasExited) { $c='0x{0:X8}' -f $p.ExitCode } else { $p.Kill(); $p.WaitForExit() }
  $txt=(Get-Content $log -ErrorAction Ignore) -join '|'
  $ok=($s -eq 'seen') -and ($txt -match 'DONE'); if (-not $ok) { $bad++ }
  "ROUND $lib $mode $n $(if($ok){'ok'}else{'BAD'}) $s code=$c $cut$txt"
  if (-not $ok) { Get-Content err.txt -Tail 15 }
}
$load | % { Stop-Process -Id $_.Id -Force -ErrorAction Ignore }
"TOTAL $lib $mode bad $bad of $n"
Start-Sleep 5
Get-WinEvent -FilterHashtable @{LogName='Application';ProviderName='Application Error'} -ErrorAction Ignore | select -First 8 | % { "EVENT $($_.Message -replace '\s+',' ')" }
exit 0
