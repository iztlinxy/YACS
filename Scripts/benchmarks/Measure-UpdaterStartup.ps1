#Requires -Version 5.1
[CmdletBinding()]
param([string]$HostPath, [ValidateRange(3, 30)][int]$Samples = 9)
$ErrorActionPreference = 'Stop'
if (!$HostPath) { $HostPath = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'yasb/services/updates/UpdaterHost.exe' }
$HostPath = (Get-Item -LiteralPath $HostPath).FullName
function Measure-Startup([string]$File, [string]$Arguments) {
    $start = [Diagnostics.ProcessStartInfo]::new($File, $Arguments)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $process = [Diagnostics.Process]::Start($start)
    try {
        $output = $process.StandardOutput.ReadToEnd()
        $errorText = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        $watch.Stop()
        if ($process.ExitCode -ne 0 -or !$output.Trim()) { throw "Startup probe failed: $errorText" }
        [Math]::Round($watch.Elapsed.TotalMilliseconds, 2)
    } finally { $process.Dispose() }
}
function Summarize($Values) {
    $sorted = @($Values | Sort-Object)
    @{ samples = @($Values); medianMs = $sorted[[int][Math]::Floor($sorted.Count / 2)]; minMs = $sorted[0]; maxMs = $sorted[-1] }
}
$firstCs = Measure-Startup $HostPath '--probe'
$cs = @()
for ($i = 0; $i -lt $Samples; $i++) {
    $cs += Measure-Startup $HostPath '--probe'
}
@{
    measuredAtUtc = [DateTime]::UtcNow.ToString('o')
    scope = 'Current compiled host only. New process startup and one output line; excludes network, package verification and installation.'
    firstCompiledMs = $firstCs
    compiled = Summarize $cs
} | ConvertTo-Json -Depth 4
