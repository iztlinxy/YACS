#Requires -Version 5.1
[CmdletBinding()]
param([string]$HostPath)
$ErrorActionPreference = 'Stop'
if (!$HostPath) { $HostPath = & "$PSScriptRoot/../../Scripts/Build-Updater.ps1" }
$HostPath = (Get-Item -LiteralPath $HostPath).FullName
$temporary = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temporary ('yacs-host-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
$root = Join-Path $fixture 'YACS test [x]'
$result = Join-Path $fixture 'state/update-result.json'
[void][IO.Directory]::CreateDirectory($root)
[IO.File]::WriteAllText((Join-Path $root '.yacs-package.json'), '{}')
[IO.File]::WriteAllText((Join-Path $root 'version.json'), '{"name":"YACS","version":"0.0.9"}')
function Assert-Host($Condition, [string]$Message) { if (!$Condition) { throw $Message } }
function Wait-HostResult {
    $watch = [Diagnostics.Stopwatch]::StartNew()
    do {
        if (Test-Path -LiteralPath $result) {
            $state = Get-Content -LiteralPath $result -Raw | ConvertFrom-Json
            if ($state.state -ne 'running') { return $state }
        }
        Start-Sleep -Milliseconds 50
    } while ($watch.ElapsedMilliseconds -lt 12000)
    throw 'The test worker did not return a result.'
}
try {
    $started = & $HostPath --root $root --tag v0.2.1 --result $result --check | ConvertFrom-Json
    Assert-Host ($started.started -and $started.pid -gt 0) ("The launcher did not confirm startup: " + ($started | ConvertTo-Json -Compress))
    $state = Wait-HostResult
    Assert-Host ($state.state -eq 'failed' -and $state.message -match 'manifest') ("The worker lost the real error: " + ($state | ConvertTo-Json -Compress))
    Assert-Host (Test-Path -LiteralPath (Join-Path $fixture 'state/update-launch.log')) 'The launch log was not written.'
    $files = @{}
    foreach ($name in @('version.json', 'yasb/config.yaml', 'glazewm/config.yaml', 'Scripts/Update-Yacs.ps1')) {
        $file = Join-Path $root $name
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $file))
        if (!(Test-Path -LiteralPath $file)) { [IO.File]::WriteAllText($file, 'fixture') }
        $files[$name] = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    }
    @{ format=1; version='0.0.9'; files=$files } | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $root '.yacs-package.json') -Encoding UTF8
    $started = & $HostPath --root $root --tag v0.2.1 --result $result --check | ConvertFrom-Json
    Assert-Host $started.started 'The second update host did not start.'
    $state = Wait-HostResult
    Assert-Host ($state.state -eq 'success') ("The compiled check did not finish: " + ($state | ConvertTo-Json -Compress))
    if (Get-Process -Id $started.pid -ErrorAction SilentlyContinue) { Wait-Process -Id $started.pid -Timeout 10 -ErrorAction SilentlyContinue }
    [void][IO.Directory]::CreateDirectory((Join-Path $root '.git'))
    $failed = & $HostPath --root $root --tag v0.2.1 --result $result --check | ConvertFrom-Json
    Assert-Host ($failed.error -match 'Git checkout') 'The launcher accepted a Git checkout.'
    $failed = & $HostPath --root $root --tag bad-tag --result $result --check | ConvertFrom-Json
    Assert-Host ($failed.error -match 'Invalid YACS release tag') 'The launcher accepted an invalid release tag.'
    $bridgeHost = Join-Path $root 'yasb/services/updates/UpdaterHost.exe'
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $bridgeHost))
    Copy-Item -LiteralPath $HostPath -Destination $bridgeHost
    $bridge = & "$PSScriptRoot/../../Scripts/Update-Yacs.ps1" -ConfigRoot $root -Tag bad-tag -ResultPath $result | ConvertFrom-Json
    Assert-Host ($bridge.error -match 'Invalid YACS release tag') 'The compatibility entry point did not delegate to the compiled host.'
    'Updater host tests passed: detached startup, native worker, real errors, success, log and validation.'
} finally {
    $resolved = [IO.Path]::GetFullPath($fixture)
    if ([IO.Path]::GetDirectoryName($resolved).TrimEnd('\') -ne $temporary.TrimEnd('\') -or
        [IO.Path]::GetFileName($resolved) -notmatch '^yacs-host-[a-f0-9]{12}$') { throw 'Unexpected test cleanup path.' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
