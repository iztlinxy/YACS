#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$SeedPackage,
    [Parameter(Mandatory)][ValidatePattern('^v\d+\.\d+\.\d+$')][string]$Tag,
    [Parameter(Mandatory)][string]$HostPath,
    [switch]$Install
)
$ErrorActionPreference = 'Stop'
if ($Install -and (Get-Process -Name yasb,glazewm -ErrorAction SilentlyContinue)) {
    throw 'Stop YASB and GlazeWM before the live updater test. This test must not restart the user desktop with fixture configuration.'
}
$SeedPackage = (Get-Item -LiteralPath $SeedPackage).FullName
$HostPath = (Get-Item -LiteralPath $HostPath).FullName
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temporary = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temporary ('yu-live-' + [guid]::NewGuid().ToString('N').Substring(0, 12))
$root = Join-Path $fixture 'Install [x]'
$resultFile = Join-Path $fixture 'state/result.json'
$worker = $null
[void][IO.Directory]::CreateDirectory($fixture)
try {
    [IO.Compression.ZipFile]::ExtractToDirectory($SeedPackage, $root)
    $baseline = (Get-Content -LiteralPath (Join-Path $root 'version.json') -Raw | ConvertFrom-Json).version
    if ($Install -and $baseline -eq $Tag.Substring(1)) { throw 'Choose a seed package with a different version from the target release.' }
    [IO.File]::WriteAllText((Join-Path $root 'yasb/.env'), 'YASB_WALLPAPERS_PATH=D:/Private pictures')
    [IO.File]::WriteAllText((Join-Path $root 'glazewm/config.yaml'), '# Local live-test rules')
    $arguments = @('--root', $root, '--tag', $Tag, '--result', $resultFile)
    if (!$Install) { $arguments += '--verify-download' }
    $started = & $HostPath @arguments | ConvertFrom-Json
    if (!$started.started -or !$started.pid) { throw ('Updater launch failed: ' + ($started | ConvertTo-Json -Compress)) }
    $worker = Get-Process -Id $started.pid -ErrorAction SilentlyContinue
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $state = $null
    do {
        if (Test-Path -LiteralPath $resultFile) {
            $state = Get-Content -LiteralPath $resultFile -Raw | ConvertFrom-Json
            if ($state.state -ne 'running') { break }
        }
        if ($worker -and $worker.HasExited) { throw 'The updater worker exited without a final result.' }
        Start-Sleep -Milliseconds 100
    } while ($watch.ElapsedMilliseconds -lt 180000)
    if ($state.state -ne 'success') { throw ('Live updater failed: ' + ($state | ConvertTo-Json -Compress)) }
    if ($worker -and !$worker.WaitForExit(10000)) { throw 'The worker did not exit after reporting success.' }
    $installed = (Get-Content -LiteralPath (Join-Path $root 'version.json') -Raw | ConvertFrom-Json).version
    $expected = if ($Install) { $Tag.Substring(1) } else { $baseline }
    if ($installed -ne $expected -or $state.root -ne $root -or $state.tag -ne $Tag) { throw 'The live update returned the wrong installation or version.' }
    if ([IO.File]::ReadAllText((Join-Path $root 'yasb/.env')) -ne 'YASB_WALLPAPERS_PATH=D:/Private pictures' -or
        [IO.File]::ReadAllText((Join-Path $root 'glazewm/config.yaml')) -ne '# Local live-test rules') { throw 'The live updater did not preserve local files.' }
    $backups = @(Get-ChildItem -LiteralPath $fixture -Directory -Filter "YACS-backup-$baseline-*")
    if ($Install) {
        if ($backups.Count -ne 1 -or (Get-Content -LiteralPath (Join-Path $backups[0].FullName 'version.json') -Raw | ConvertFrom-Json).version -ne $baseline) { throw 'The original installation was not backed up.' }
    } elseif ($backups.Count) { throw 'Verification unexpectedly replaced the installation.' }
    if (Get-ChildItem -LiteralPath $fixture -Force -Filter '.yacs-stage-*') { throw 'The live updater left a staging folder.' }
    $log = Get-Content -LiteralPath (Join-Path $fixture 'state/update-launch.log') -Raw
    if ($Install) {
        if ($log -notmatch 'Files applied:' -or $log -notmatch 'Completed:') { throw 'The updater did not log the completed transaction.' }
        "Live updater passed: $baseline -> $installed; download, verification, replacement, local files, backup and final status."
    } else {
        if ($log -notmatch 'Verified:') { throw 'The updater did not log completed verification.' }
        "Live updater preflight passed: $Tag; launch, HTTPS download, checksum/inventory verification, final status; installation remains $baseline."
    }
    ($log -split '\r?\n' | Where-Object { $_ -match 'Files applied:|Completed:|Verified:' })
} catch {
    if (Test-Path -LiteralPath $resultFile) { Write-Host (Get-Content -LiteralPath $resultFile -Raw) }
    $logPath = Join-Path $fixture 'state/update-launch.log'
    if (Test-Path -LiteralPath $logPath) { Get-Content -LiteralPath $logPath -Tail 8 | ForEach-Object { Write-Host $_ } }
    throw
} finally {
    if ($worker) {
        if (!$worker.HasExited) { $worker.Kill(); $worker.WaitForExit() }
        $worker.Dispose()
    }
    $actual = [IO.Path]::GetFullPath($fixture)
    if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -ne $temporary.TrimEnd('\') -or
        [IO.Path]::GetFileName($actual) -notmatch '\Ayu-live-[a-f0-9]{12}\z') { throw 'Unexpected live updater cleanup path.' }
    Remove-Item -LiteralPath $actual -Recurse -Force
}
