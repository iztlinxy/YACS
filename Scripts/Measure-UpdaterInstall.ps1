#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$HostPath,
    [ValidateRange(3, 9)][int]$Samples = 5
)
$ErrorActionPreference = 'Stop'
$Package = (Get-Item -LiteralPath $Package).FullName
if (!$HostPath) { $HostPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'yasb/services/updates/UpdaterHost.exe' }
[void][Reflection.Assembly]::Load([IO.File]::ReadAllBytes((Get-Item -LiteralPath $HostPath).FullName))
. "$PSScriptRoot/Update-Yacs.ps1"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temp ('yacs-bench-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($fixture)
function Measure-Install([bool]$Native) {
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
    if ($Native) { $result = [UpdaterHost]::Install($folder, $Package, $target, [Action]{}) }
    else { $null = Install-YacsUpdate $folder $Package $target }
    $watch.Stop()
    $sample = @{ totalMs = [Math]::Round($watch.Elapsed.TotalMilliseconds, 2) }
    if ($Native) {
        $sample.verifyMs = $result.VerifyMs
        $sample.mergeMs = $result.MergeMs
        $sample.replaceMs = $result.ReplaceMs
    }
    $sample
}
function Summarize($Values) {
    $sorted = @($Values.totalMs | Sort-Object)
    @{ samples = @($Values); medianMs = $sorted[[int][Math]::Floor($sorted.Count / 2)]; minMs = $sorted[0]; maxMs = $sorted[-1] }
}
try {
    # Warm both implementations; setup, download and real desktop stops are outside this measurement.
    $null = Measure-Install $false
    $null = Measure-Install $true
    $ps = @(); $cs = @()
    for ($i = 0; $i -lt $Samples; $i++) {
        if ($i % 2 -eq 0) { $ps += Measure-Install $false; $cs += Measure-Install $true }
        else { $cs += Measure-Install $true; $ps += Measure-Install $false }
    }
    @{
        measuredAtUtc = [DateTime]::UtcNow.ToString('o')
        scope = 'Warm offline installation of the same ZIP: extraction, inventory/hash checks, preservation and folder replacement. Excludes fixture setup, process startup, downloads and desktop restart.'
        package = [IO.Path]::GetFileName($Package)
        packageSha256 = (Get-FileHash -LiteralPath $Package -Algorithm SHA256).Hash
        powershell = Summarize $ps
        compiled = Summarize $cs
    } | ConvertTo-Json -Depth 5
} finally {
    $actual = (Get-Item -LiteralPath $fixture).FullName
    if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -eq $temp.TrimEnd('\') -and
        [IO.Path]::GetFileName($actual) -match '\Ayacs-bench-[0-9a-f]{32}\z') {
        Remove-Item -LiteralPath $actual -Recurse -Force
    }
}
