#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$HostPath,
    [ValidateRange(3, 9)][int]$Samples = 5
)
$ErrorActionPreference = 'Stop'
$Package = (Get-Item -LiteralPath $Package).FullName
if (!$HostPath) { $HostPath = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'yasb/services/updates/UpdaterHost.exe' }
[void][Reflection.Assembly]::Load([IO.File]::ReadAllBytes((Get-Item -LiteralPath $HostPath).FullName))
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temp ('yacs-bench-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($fixture)
function Measure-Install {
    $folder = Join-Path $fixture ([guid]::NewGuid().ToString('N'))
    [IO.Compression.ZipFile]::ExtractToDirectory($Package, $folder)
    $manifest = Join-Path $folder '.yacs-package.json'
    $inventory = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
    $target = $inventory.version
    $inventory.version = '0.0.0'
    $inventory | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifest -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $folder 'version.json') -Value '{"name":"YACS","version":"0.0.0"}' -Encoding UTF8
    [IO.File]::WriteAllText((Join-Path $folder 'yasb/.env'), 'YASB_WALLPAPERS_PATH=D:/Pictures')
    [IO.File]::WriteAllText((Join-Path $folder 'glazewm/config.yaml'), '# Local rules')
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $result = [UpdaterHost]::Install($folder, $Package, $target, [Action]{})
    $watch.Stop()
    @{
        totalMs = [Math]::Round($watch.Elapsed.TotalMilliseconds, 2)
        verifyMs = $result.VerifyMs
        mergeMs = $result.MergeMs
        replaceMs = $result.ReplaceMs
    }
}
function Summarize($Values) {
    $sorted = @($Values.totalMs | Sort-Object)
    @{ samples = @($Values); medianMs = $sorted[[int][Math]::Floor($sorted.Count / 2)]; minMs = $sorted[0]; maxMs = $sorted[-1] }
}
try {
    # Warm the compiled engine; setup, downloads and real desktop stops are outside the timer.
    $null = Measure-Install
    $measurements = @(for ($i = 0; $i -lt $Samples; $i++) { Measure-Install })
    @{
        measuredAtUtc = [DateTime]::UtcNow.ToString('o')
        scope = 'Current compiled engine only. Warm offline installation of the ZIP: extraction, inventory/hash checks, preservation and folder replacement. Excludes fixture setup, process startup, downloads and desktop restart.'
        package = [IO.Path]::GetFileName($Package)
        packageSha256 = (Get-FileHash -LiteralPath $Package -Algorithm SHA256).Hash
        compiled = Summarize $measurements
    } | ConvertTo-Json -Depth 5
} finally {
    $actual = (Get-Item -LiteralPath $fixture).FullName
    if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -eq $temp.TrimEnd('\') -and
        [IO.Path]::GetFileName($actual) -match '\Ayacs-bench-[0-9a-f]{32}\z') {
        Remove-Item -LiteralPath $actual -Recurse -Force
    }
}
