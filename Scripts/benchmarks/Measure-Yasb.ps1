#Requires -Version 5.1
<#
.SYNOPSIS
Sample a running YASB process without reloading the desktop or reading settings.
#>
[CmdletBinding()]
param([ValidateRange(1, 720)][int]$Intervals = 60, [int]$ProcessId)

$ErrorActionPreference = 'Stop'
$processes = @(Get-Process -Name yasb | Where-Object { !$ProcessId -or $_.Id -eq $ProcessId })
if ($processes.Count -ne 1) { throw 'Select one running YASB instance with -ProcessId.' }
$process = $processes[0]
$start = [DateTime]::UtcNow
$watch = [Diagnostics.Stopwatch]::StartNew()
$rows = foreach ($i in 0..$Intervals) {
    if ($i) {
        Start-Sleep -Milliseconds ([Math]::Max(1, 5000 * $i - $watch.ElapsedMilliseconds))
    }
    $process.Refresh()
    if ($process.HasExited) { throw 'YASB exited during sampling.' }
    [ordered]@{
        ms = $watch.ElapsedMilliseconds
        cpuMs = $process.TotalProcessorTime.TotalMilliseconds
        workingBytes = $process.WorkingSet64
        privateBytes = $process.PrivateMemorySize64
        threads = $process.Threads.Count
        handles = $process.HandleCount
    }
}
@{
    startUtc = $start.ToString('o')
    logicalProcessors = [Environment]::ProcessorCount
    version = $process.FileVersion
    rows = $rows
} | ConvertTo-Json -Depth 5
