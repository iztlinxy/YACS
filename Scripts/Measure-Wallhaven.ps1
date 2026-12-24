#Requires -Version 5.1
[CmdletBinding()]
param([ValidateRange(3, 15)][int]$Samples = 7, [string]$Runner)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
if (!$Runner) { $Runner = & "$PSScriptRoot/Build-Wallhaven.ps1" }
$Runner = (Get-Item -LiteralPath $Runner).FullName
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temp ('yacs-wallhaven-bench-' + [guid]::NewGuid().ToString('N').Substring(0, 12))
[void][IO.Directory]::CreateDirectory($fixture)
$powershell = Join-Path $env:WINDIR 'System32/WindowsPowerShell/v1.0/powershell.exe'
function Median($Values) {
    $sorted = @($Values | Sort-Object)
    $middle = [int][Math]::Floor($sorted.Count / 2)
    if ($sorted.Count % 2) { return $sorted[$middle] }
    ($sorted[$middle - 1] + $sorted[$middle]) / 2
}
function Summarize($Values) {
    @{
        medianElapsedMs = Median $Values.elapsedMs
        medianCpuMs = Median $Values.cpuMs
        medianPeakWorkingSetMiB = Median $Values.peakWorkingSetMiB
        medianObservedPeakPrivateMiB = Median $Values.observedPeakPrivateMiB
        minElapsedMs = ($Values.elapsedMs | Measure-Object -Minimum).Minimum
        maxElapsedMs = ($Values.elapsedMs | Measure-Object -Maximum).Maximum
        samples = @($Values)
    }
}
function Measure-Operation([string]$Operation, [bool]$Compiled) {
    $download = Join-Path $fixture 'downloads/wallhaven-abc123.png'
    if (Test-Path -LiteralPath $download) { Remove-Item -LiteralPath $download -Force }
    if ($Operation -eq 'Thumbnail') {
        $cli = @('-Operation', 'Thumbnail', '-Id', 'abc123', '-Destination', (Join-Path $fixture 'cache'))
        $file = if ($Compiled) { $Runner } else { $powershell }
        $arguments = if ($Compiled) { $cli } else {
            @('-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'RemoteSigned', '-File', "$repo/yasb/services/wallhaven/Wallhaven.ps1") + $cli
        }
    } else {
        $file = if ($Compiled) { $nativeFixture } else { $powershell }
        $arguments = if ($Compiled) { @('benchmark', $fixture, $Operation) } else {
            @('-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'RemoteSigned', '-File', "$repo/tests/WallhavenFixture.ps1", '-Fixture', $fixture, '-Operation', $Operation)
        }
    }
    $sample = [WallhavenFixture]::Measure($file, [string[]]$arguments)
    if ($sample.ExitCode -ne 0) { throw "Benchmark failed: $($sample.Error)" }
    $response = $sample.Output | ConvertFrom-Json
    if ($response.error) { throw $response.error }
    if ($Operation -eq 'Search' -and ($response.items.Count -ne 24 -or $response.page -ne 2)) { throw 'Invalid search benchmark result.' }
    if ($Operation -eq 'Thumbnail' -and !$response.cached) { throw 'Cached preview benchmark made an unexpected request.' }
    if ($Operation -eq 'Download' -and ($response.cached -or (Get-Item -LiteralPath $response.path).Length -ne 2MB)) { throw 'Invalid download benchmark result.' }
    @{
        elapsedMs = [Math]::Round($sample.ElapsedMs, 2)
        cpuMs = [Math]::Round($sample.CpuMs, 2)
        peakWorkingSetMiB = [Math]::Round($sample.PeakWorkingSetMiB, 2)
        observedPeakPrivateMiB = [Math]::Round($sample.ObservedPeakPrivateMiB, 2)
    }
}
try {
    $nativeFixture = & "$repo/tests/Build-WallhavenFixture.ps1" -OutputPath (Join-Path $fixture 'WallhavenFixture.exe')
    [void][Reflection.Assembly]::Load([IO.File]::ReadAllBytes($nativeFixture))
    $items = @(for ($index = 0; $index -lt 24; $index++) {
        $id = 'ab{0:0000}' -f $index
        @{ id=$id; purity='sfw'; file_type='image/png'; file_size=2MB; resolution='1920x1080'; path="https://w.wallhaven.cc/full/ab/wallhaven-$id.png"; thumbs=@{large="https://th.wallhaven.cc/lg/ab/$id.jpg"} }
    })
    @{data=$items; meta=@{current_page=2;last_page=4;total=80}} | ConvertTo-Json -Depth 6 -Compress | Set-Content -LiteralPath (Join-Path $fixture 'search.json') -Encoding UTF8
    $item = $items[0].Clone(); $item.id = 'abc123'; $item.path = 'https://w.wallhaven.cc/full/ab/wallhaven-abc123.png'
    @{data=$item} | ConvertTo-Json -Depth 6 -Compress | Set-Content -LiteralPath (Join-Path $fixture 'detail.json') -Encoding UTF8
    $payload = New-Object byte[] 2MB
    [byte[]]$signature = 137,80,78,71,13,10,26,10
    [Array]::Copy($signature, $payload, 8)
    [IO.File]::WriteAllBytes((Join-Path $fixture 'payload.bin'), $payload)
    Add-Type -AssemblyName System.Drawing
    $bitmap = [Drawing.Bitmap]::new(64,64)
    try { $bitmap.Save((Join-Path $fixture 'preview.jpg'), [Drawing.Imaging.ImageFormat]::Jpeg) } finally { $bitmap.Dispose() }
    [void][IO.Directory]::CreateDirectory((Join-Path $fixture 'cache'))
    Copy-Item -LiteralPath (Join-Path $fixture 'preview.jpg') -Destination (Join-Path $fixture 'cache/abc123.jpg')
    $scenarios = @{}
    foreach ($operation in @('Search', 'Thumbnail', 'Download')) {
        $null = Measure-Operation $operation $false
        $null = Measure-Operation $operation $true
        $ps = @(); $cs = @()
        for ($i = 0; $i -lt $Samples; $i++) {
            if ($i % 2 -eq 0) { $ps += Measure-Operation $operation $false; $cs += Measure-Operation $operation $true }
            else { $cs += Measure-Operation $operation $true; $ps += Measure-Operation $operation $false }
        }
        $scenarios[$operation] = @{ powershell = Summarize $ps; compiled = Summarize $cs }
    }
    @{
        measuredAtUtc=[DateTime]::UtcNow.ToString('o'); os=[Environment]::OSVersion.VersionString; architecture=$env:PROCESSOR_ARCHITECTURE
        powershellVersion=(& $powershell -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.ToString()')
        pollIntervalMs=2; samplesPerEngine=$Samples
        scope='Fresh process per sample, alternating engines after one warm-up each. Search uses 24 local API records; Download copies a synthetic 2 MiB PNG-signature payload via injected transport. Thumbnail uses actual production CLI and a valid cached JPEG. Excludes internet, curl children, QML and fixture setup. Memory is the parent process only: last observed OS peak working set and sampled peak private bytes; peaks near exit may be missed.'
        sourceSha256=(Get-FileHash -LiteralPath "$repo/yasb/services/wallhaven/WallhavenClient.cs" -Algorithm SHA256).Hash
        legacySha256=(Get-FileHash -LiteralPath "$repo/yasb/services/wallhaven/Wallhaven.ps1" -Algorithm SHA256).Hash
        scenarios=$scenarios
    } | ConvertTo-Json -Depth 8
} finally {
    $actual = (Get-Item -LiteralPath $fixture).FullName
    if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -eq $temp.TrimEnd('\') -and
        [IO.Path]::GetFileName($actual) -match '\Ayacs-wallhaven-bench-[0-9a-f]{12}\z') {
        Remove-Item -LiteralPath $actual -Recurse -Force
    }
}
