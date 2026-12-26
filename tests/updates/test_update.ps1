#Requires -Version 5.1
param([Parameter(Mandatory)][string]$Package, [string]$NativeHost, [string]$BaselinePackage)
$ErrorActionPreference = 'Stop'
$Package = (Get-Item -LiteralPath $Package).FullName
if ($BaselinePackage) { $BaselinePackage = (Get-Item -LiteralPath $BaselinePackage).FullName }
if (!$NativeHost) { $NativeHost = & "$PSScriptRoot/../../Scripts/Build-Updater.ps1" }
[void][Reflection.Assembly]::Load([IO.File]::ReadAllBytes((Get-Item -LiteralPath $NativeHost).FullName))
function Install-YacsUpdate([string]$Root, [string]$Package, [string]$Version, [scriptblock]$BeforeReplace = {}) {
    try { [UpdaterHost]::Install($Root, $Package, $Version, [Action]$BeforeReplace).Backup }
    catch { throw $_.Exception.GetBaseException() }
}
function Get-InstalledVersion([string]$Folder) {
    (Get-Content -LiteralPath (Join-Path $Folder 'version.json') -Raw | ConvertFrom-Json).version
}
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
    $checksum = (Get-Content -LiteralPath "$Package.sha256" -Raw).Trim()
    Assert-Update ($checksum -ceq ((Get-FileHash -LiteralPath $Package -Algorithm SHA256).Hash + '  ' + [IO.Path]::GetFileName($Package))) 'Package checksum matches the build'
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
    # Windows resolves these names without case sensitivity; merging must do the same.
    [IO.File]::Move((Join-Path $root 'version.json'), (Join-Path $root 'version.tmp'))
    [IO.File]::Move((Join-Path $root 'version.tmp'), (Join-Path $root 'VERSION.JSON'))

    $badZip = Join-Path $fixture 'invalid.zip'
    $archive = [IO.Compression.ZipFile]::Open($badZip, [IO.Compression.ZipArchiveMode]::Create)
    try { [void]$archive.CreateEntry('../outside.txt') } finally { $archive.Dispose() }

    $failed = $false
    try { Install-YacsUpdate $root $badZip $current } catch { $failed = $_.Exception.Message -like 'Invalid YACS package path*' }
    Assert-Update ($failed -and !(Test-Path -LiteralPath (Join-Path $fixture 'outside.txt'))) 'Reject ZIP paths outside the package'

    $duplicateZip = Join-Path $fixture 'duplicate.zip'
    $archive = [IO.Compression.ZipFile]::Open($duplicateZip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        [void]$archive.CreateEntry('version.json')
        [void]$archive.CreateEntry('VERSION.JSON')
    } finally { $archive.Dispose() }
    $failed = $false
    try { Install-YacsUpdate $root $duplicateZip $current }
    catch { $failed = $_.Exception.Message -eq 'The YACS ZIP contains duplicate file paths.' }
    Assert-Update $failed 'Reject duplicate ZIP names with Windows case rules'

    $tamperedZip = Join-Path $fixture 'tampered.zip'
    Copy-Item -LiteralPath $Package -Destination $tamperedZip
    $archive = [IO.Compression.ZipFile]::Open($tamperedZip, [IO.Compression.ZipArchiveMode]::Update)
    try {
        $archive.GetEntry('glazewm/config.yaml').Delete()
        $writer = [IO.StreamWriter]::new($archive.CreateEntry('glazewm/config.yaml').Open())
        try { $writer.Write('# Does not match inventory') } finally { $writer.Dispose() }
    } finally { $archive.Dispose() }
    $failed = $false
    try { Install-YacsUpdate $root $tamperedZip $current { throw 'Validation ran too late' } }
    catch { $failed = $_.Exception.Message -like 'YACS package file failed verification:*' }
    Assert-Update ($failed -and (Get-InstalledVersion $root) -eq '0.0.9') 'Reject changed package contents before stopping the desktop'

    $verified = [UpdaterHost]::VerifyPackage($root, $Package, $current)
    Assert-Update (!$verified.Backup -and (Get-InstalledVersion $root) -eq '0.0.9' -and !(Get-ChildItem -LiteralPath $fixture -Directory -Filter 'YACS-backup-*')) 'Preflight verifies the package without replacing or backing up the installation'
    $failed = $false
    try { [void][UpdaterHost]::VerifyPackage($root, $tamperedZip, $current) }
    catch { $failed = $_.Exception.GetBaseException().Message -like 'YACS package file failed verification:*' }
    Assert-Update $failed 'Preflight rejects changed package contents'

    $failed = $false
    try { Install-YacsUpdate $root $Package $current { throw 'Desktop did not stop' } }
    catch {
        if ($_.Exception.Message -ne 'Desktop did not stop') { throw }
        $failed = $true
    }
    Assert-Update ($failed -and (Get-InstalledVersion $root) -eq '0.0.9') 'Failure before replacement leaves the previous installation in place'

    $backup = Install-YacsUpdate $root $Package $current
    Assert-Update ((Get-InstalledVersion $root) -eq $current -and (Get-Content -LiteralPath $inventoryPath -Raw | ConvertFrom-Json).version -eq $current) 'Update replaces the version and inventory'
    Assert-Update ((Get-Content -LiteralPath $envFile -Raw) -eq 'YASB_WALLPAPERS_PATH=D:/Pictures') 'Update preserves private local files'
    Assert-Update ((Get-Content -LiteralPath $configFile -Raw) -eq '# My rules') 'Update preserves modified managed files'
    Assert-Update (!(Test-Path -LiteralPath $staleFile)) 'Update retires unchanged files removed from the release'
    Assert-Update ($backup -like "$fixture*YACS-backup-0.0.9-*" -and (Get-InstalledVersion $backup) -eq '0.0.9') 'The original version remains in its backup folder'
    Assert-Update (!(Get-ChildItem -LiteralPath $fixture -Force -Filter '.yacs-stage-*')) 'No staging folders remain'

    if ($BaselinePackage) {
        $upgrade = Join-Path $fixture 'Published baseline'
        [IO.Compression.ZipFile]::ExtractToDirectory($BaselinePackage, $upgrade)
        $before = Get-InstalledVersion $upgrade
        [IO.File]::WriteAllText((Join-Path $upgrade 'yasb/.env'), 'YASB_WALLPAPERS_PATH=D:/Private pictures')
        [IO.File]::WriteAllText((Join-Path $upgrade 'glazewm/config.yaml'), '# Published baseline local rules')
        $previous = Install-YacsUpdate $upgrade $Package $current
        Assert-Update ((Get-InstalledVersion $upgrade) -eq $current -and (Get-InstalledVersion $previous) -eq $before) "Published $before upgrades to $current and retains its backup"
        Assert-Update ([IO.File]::ReadAllText((Join-Path $upgrade 'yasb/.env')) -eq 'YASB_WALLPAPERS_PATH=D:/Private pictures' -and
            [IO.File]::ReadAllText((Join-Path $upgrade 'glazewm/config.yaml')) -eq '# Published baseline local rules') 'Published-release upgrade preserves local files'
        $updated = Get-Content -LiteralPath (Join-Path $upgrade '.yacs-package.json') -Raw | ConvertFrom-Json
        foreach ($managed in @('yasb/services/updates/UpdaterHost.exe', 'yasb/services/wallhaven/WallhavenClient.exe', 'Scripts/Update-Yacs.ps1')) {
            Assert-Update ((Get-FileHash -LiteralPath (Join-Path $upgrade $managed) -Algorithm SHA256).Hash -eq $updated.files.$managed) "Published-release upgrade installs $managed"
        }
    }
} finally {
    if ([IO.Directory]::Exists($fixture)) {
        $actual = (Get-Item -LiteralPath $fixture).FullName
        if ([IO.Path]::GetDirectoryName($actual).TrimEnd('\') -eq $temp.TrimEnd('\') -and
            [IO.Path]::GetFileName($actual) -match '\Ayacs-test-[0-9a-f]{32}\z') {
            Remove-Item -LiteralPath $actual -Recurse -Force
        }
    }
}
