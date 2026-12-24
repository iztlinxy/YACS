#Requires -Version 5.1
[CmdletBinding()]
param([string]$HostPath, [ValidateRange(3, 30)][int]$Samples = 9)
$ErrorActionPreference = 'Stop'
if (!$HostPath) { $HostPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'yasb/services/updates/UpdaterHost.exe' }
$HostPath = (Get-Item -LiteralPath $HostPath).FullName
$powershell = Join-Path $env:WINDIR 'System32/WindowsPowerShell/v1.0/powershell.exe'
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
$psArguments = '-NoLogo -NoProfile -NonInteractive -Command "[Console]::Write(''ready'')"'
$firstPs = Measure-Startup $powershell $psArguments
$firstCs = Measure-Startup $HostPath '--probe'
$ps = @()
$cs = @()
for ($i = 0; $i -lt $Samples; $i++) {
    $ps += Measure-Startup $powershell $psArguments
    $cs += Measure-Startup $HostPath '--probe'
}
@{
    measuredAtUtc = [DateTime]::UtcNow.ToString('o')
    scope = 'New process startup and one output line only; excludes network, package verification and installation.'
    firstPowerShellMs = $firstPs
    firstCompiledMs = $firstCs
    powershell = Summarize $ps
    compiled = Summarize $cs
} | ConvertTo-Json -Depth 4
