#Requires -Version 5.1
param([Parameter(Mandatory)][string]$Package)
$ErrorActionPreference = 'Stop'
$Package = (Get-Item -LiteralPath $Package).FullName
. "$PSScriptRoot/../Scripts/Update-Yacs.ps1"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Assert-Update($Condition, [string]$Message) {
    if (!$Condition) { throw $Message }
    Write-Output "OK - $Message"
}

$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = Join-Path $temp ('yacs-test-' + [guid]::NewGuid().ToString('N'))
$root = Join-Path $fixture 'YACS prueba [x]'
[void][IO.Directory]::CreateDirectory($fixture)
try {
    Confirm-YacsChecksum $Package "$Package.sha256" ([IO.Path]::GetFileName($Package))
    [IO.Compression.ZipFile]::ExtractToDirectory($Package, $root)
    $inventoryPath = Join-Path $root '.yacs-package.json'
    $inventory = Get-Content -LiteralPath $inventoryPath -Raw | ConvertFrom-Json
    $current = $inventory.version
    Assert-Update (!(Test-Path -LiteralPath (Join-Path $root 'YACS.exe'))) 'ZIP contains configuration without a launcher'

    $envFile = Join-Path $root 'yasb/.env'
    $configFile = Join-Path $root 'glazewm/config.yaml'
    $staleFile = Join-Path $root 'yasb/obsolete.qml'
    [IO.File]::WriteAllText($envFile, 'YASB_WALLPAPERS_PATH=D:/Pictures')
    [IO.File]::WriteAllText($configFile, '# My rules')
    [IO.File]::WriteAllText($staleFile, 'unchanged obsolete file')
    $inventory.files | Add-Member -NotePropertyName 'yasb/obsolete.qml' -NotePropertyValue (Get-FileHash -LiteralPath $staleFile).Hash
    $inventory.version = '0.0.9'
    $inventory | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $inventoryPath -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $root 'version.json') -Value '{"name":"YACS","version":"0.0.9"}' -Encoding UTF8

    $badZip = Join-Path $fixture 'invalid.zip'
    $archive = [IO.Compression.ZipFile]::Open($badZip, [IO.Compression.ZipArchiveMode]::Create)
    try { [void]$archive.CreateEntry('../outside.txt') } finally { $archive.Dispose() }

    $failed = $false
    try { Install-YacsUpdate $root $badZip $current } catch { $failed = $_.Exception.Message -like 'Invalid YACS package path*' }
    Assert-Update ($failed -and !(Test-Path -LiteralPath (Join-Path $fixture 'outside.txt'))) 'Reject ZIP paths outside the package'
    $failed = $false
    try { Install-YacsUpdate $root $Package $current { throw 'Desktop did not stop' } }
    catch {
        if ($_.Exception.Message -ne 'Desktop did not stop') { throw }
        $failed = $true
    }
    Assert-Update ($failed -and (Get-YacsInventory $root).Version -eq '0.0.9') 'Failure before replacement leaves the previous installation in place'

    $backup = Install-YacsUpdate $root $Package $current
    Assert-Update ((Get-YacsInventory $root).Version -eq $current) 'Update replaces the version and inventory'
    Assert-Update ((Get-Content -LiteralPath $envFile -Raw) -eq 'YASB_WALLPAPERS_PATH=D:/Pictures') 'Update preserves private local files'
    Assert-Update ((Get-Content -LiteralPath $configFile -Raw) -eq '# My rules') 'Update preserves modified managed files'
    Assert-Update (!(Test-Path -LiteralPath $staleFile)) 'Update retires unchanged files removed from the release'
    Assert-Update ($backup -like "$fixture*YACS-backup-0.0.9-*" -and (Get-YacsInventory $backup).Version -eq '0.0.9') 'The original version remains in its backup folder'
    Assert-Update (!(Get-ChildItem -LiteralPath $fixture -Force -Filter '.yacs-stage-*')) 'No staging folders remain'
} finally {
    if ([IO.Directory]::Exists($fixture)) {
        $actual = (Get-Item -LiteralPath $fixture).FullName
        if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -eq $temp.TrimEnd('\') -and
            [IO.Path]::GetFileName($actual) -match '\Ayacs-test-[0-9a-f]{32}\z') {
            Remove-Item -LiteralPath $actual -Recurse -Force
        }
    }
}
