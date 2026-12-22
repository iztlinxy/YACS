#Requires -Version 5.1
[CmdletBinding()]
param([string]$ConfigRoot, [string]$Tag)

function Assert-YacsRelativePath([string]$Name) {
    $badParts = @($Name -split '/' | Where-Object {
        !$_ -or $_ -match '[. ]$|^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'
    })
    if ($Name -match '[\\:"<>|?*\x00-\x1f]' -or $badParts.Count) {
        throw "Invalid YACS package path '$Name'."
    }
}

function Get-YacsInventory([string]$Root) {
    $manifest = Get-Content -LiteralPath (Join-Path $Root '.yacs-package.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $version = Get-Content -LiteralPath (Join-Path $Root 'version.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($manifest.format -ne 1 -or $version.name -cne 'YACS' -or $version.version -cne $manifest.version -or
        $manifest.version -cnotmatch '\A(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-beta\.[1-9][0-9]*)?\z') {
        throw 'Invalid YACS package manifest.'
    }
    $files = @{}
    foreach ($entry in $manifest.files.PSObject.Properties) {
        Assert-YacsRelativePath $entry.Name
        if ($entry.Name -eq '.yacs-package.json' -or $files.ContainsKey($entry.Name) -or $entry.Value -notmatch '\A[0-9a-fA-F]{64}\z') {
            throw 'Invalid YACS package file inventory.'
        }
        $files[$entry.Name] = $entry.Value
    }
    foreach ($file in 'version.json', 'yasb/config.yaml', 'glazewm/config.yaml', 'Scripts/Update-Yacs.ps1') {
        if (!$files.ContainsKey($file)) { throw "Missing '$file' in the YACS inventory." }
    }
    @{ Version = $version.version; Files = $files }
}

function Get-YacsFiles([string]$Folder) {
    $item = Get-Item -LiteralPath $Folder -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "YACS cannot update linked paths: $Folder" }
    foreach ($entry in Get-ChildItem -LiteralPath $Folder -Force) {
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "YACS cannot update linked paths: $($entry.FullName)" }
        if ($entry.PSIsContainer) { Get-YacsFiles $entry.FullName }
        else { $entry }
    }
}

function Confirm-YacsChecksum([string]$Package, [string]$Checksum, [string]$Name) {
    $expected = ((Get-Content -LiteralPath $Checksum -Raw -Encoding ASCII).Trim() -split '\s+', 2)
    if ($expected.Count -ne 2 -or $expected[1] -cne $Name -or
        (Get-FileHash -LiteralPath $Package -Algorithm SHA256).Hash -ne $expected[0]) {
        throw 'The downloaded YACS ZIP does not match its SHA-256 checksum.'
    }
}

function Remove-YacsStagingFolder([string]$Path, [string]$Parent) {
    if (![IO.Directory]::Exists($Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Parent.FullName -ne $Parent -or $item.Name -notmatch '\A\.yacs-stage-[a-z0-9]{11}\z' -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Unexpected YACS staging folder.' }
    Remove-Item -LiteralPath $item.FullName -Recurse -Force
}

function Install-YacsUpdate([string]$Root, [string]$Package, [string]$Version, [scriptblock]$BeforeReplace = {}) {
    $Root = (Get-Item -LiteralPath $Root -Force).FullName.TrimEnd('\')
    if ([IO.Path]::GetPathRoot($Root).TrimEnd('\') -eq $Root -or (Test-Path -LiteralPath (Join-Path $Root '.git'))) {
        throw 'Use an extracted YACS ZIP in its own folder. Update a Git checkout with Git.'
    }
    $baseline = Get-YacsInventory $Root
    if ($baseline.Version -eq $Version) { throw 'This version of YACS is already installed.' }
    Get-YacsFiles $Root | Out-Null
    $parent = [IO.Path]::GetDirectoryName($Root)
    $stage = Join-Path $parent ('.yacs-stage-' + [IO.Path]::GetRandomFileName().Replace('.', ''))
    $backup = Join-Path $parent ("YACS-backup-$($baseline.Version)-" + [guid]::NewGuid().ToString('N').Substring(0, 8))

    try {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead($Package)
        try {
            $paths = @{}
            foreach ($entry in $archive.Entries) {
                Assert-YacsRelativePath $entry.FullName
                if ($paths.ContainsKey($entry.FullName)) { throw 'The YACS ZIP contains duplicate file paths.' }
                $paths[$entry.FullName] = $true
            }
            [IO.Compression.ZipFileExtensions]::ExtractToDirectory($archive, $stage)
        } finally { $archive.Dispose() }

        $incoming = Get-YacsInventory $stage
        if ($incoming.Version -cne $Version -or $paths.Count -ne ($incoming.Files.Count + 1)) {
            throw 'The YACS ZIP does not match its release or inventory.'
        }
        foreach ($name in $incoming.Files.Keys) {
            $file = Join-Path $stage $name
            if (!$paths.ContainsKey($name) -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $incoming.Files[$name]) {
                throw "YACS package file failed verification: $name"
            }
        }

        & $BeforeReplace
        foreach ($file in Get-YacsFiles $Root) {
            $name = $file.FullName.Substring($Root.Length + 1).Replace('\', '/')
            if ($name -in '.yacs-package.json', 'version.json') { continue }
            if ($baseline.Files.ContainsKey($name) -and (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -eq $baseline.Files[$name]) { continue }
            $destination = Join-Path $stage $name
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($destination))
            [IO.File]::Copy($file.FullName, $destination, $true)
        }

        [IO.Directory]::Move($Root, $backup)
        try { [IO.Directory]::Move($stage, $Root) }
        catch {
            [IO.Directory]::Move($backup, $Root)
            throw
        }
        $backup
    } finally { Remove-YacsStagingFolder $stage $parent }
}

function Get-YacsDesktopProcess([string]$Name, [int]$Session) {
    $apps = @(Get-Process -Name $Name -ErrorAction SilentlyContinue)
    if ($apps | Where-Object SessionId -ne $Session) { throw "$Name is running in another Windows session." }
    $apps
}

function Stop-YacsDesktopProcess([string]$Name, [string]$Tool, [string]$Arguments, [int]$Session) {
    if (!(Get-YacsDesktopProcess $Name $Session)) { return }
    $command = Start-Process -FilePath $Tool -ArgumentList $Arguments -WindowStyle Hidden -PassThru
    try {
        if (!$command.WaitForExit(15000)) { throw "$Name did not respond to its stop command." }
    } finally { $command.Dispose() }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    while (Get-YacsDesktopProcess $Name $Session) {
        if ($watch.ElapsedMilliseconds -ge 15000) { throw "$Name did not exit. The YACS files were left in place." }
        Start-Sleep -Milliseconds 100
    }
}

function Set-YacsUpdateResult([string]$State, [string]$Message) {
    @{ root = $ConfigRoot; tag = $Tag; state = $State; message = $Message;
       time = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() } | ConvertTo-Json -Compress |
        Set-Content -LiteralPath $resultPath -Encoding UTF8
}

if ($MyInvocation.InvocationName -eq '.') { return }

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$ConfigRoot = (Get-Item -LiteralPath $ConfigRoot -Force).FullName
if ($Tag -cnotmatch '\Av(?:0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-beta\.[1-9][0-9]*)?\z') { throw 'Invalid YACS release tag.' }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$temp = [IO.Path]::GetTempPath()
Set-Location -LiteralPath $temp
[Environment]::CurrentDirectory = $temp
$session = [Diagnostics.Process]::GetCurrentProcess().SessionId
$resultDir = Join-Path $env:LOCALAPPDATA 'YASB/data/IztliDots'
[void][IO.Directory]::CreateDirectory($resultDir)
$resultPath = Join-Path $resultDir 'update-result.json'
$mutex = [Threading.Mutex]::new($false, 'Local\YACS-ZIP-Update')
$locked = $false
$zip = Join-Path $temp ('yacs-' + [guid]::NewGuid().ToString('N') + '.zip')
$desktopStopped = $false
try {
    try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
    if (!$locked) { return }
    Set-YacsUpdateResult 'running' 'Downloading and verifying the YACS update…'
    $name = "YACS-$Tag.zip"
    $download = "https://github.com/iztlinxy/YACS/releases/download/$Tag/$name"
    Invoke-WebRequest -Uri "$download.sha256" -UseBasicParsing -TimeoutSec 30 -OutFile "$zip.sha256"
    Invoke-WebRequest -Uri $download -UseBasicParsing -TimeoutSec 120 -OutFile $zip
    Confirm-YacsChecksum $zip "$zip.sha256" $name
    $backup = Install-YacsUpdate $ConfigRoot $zip $Tag.Substring(1) {
        $script:restartYasb = [bool](Get-YacsDesktopProcess 'yasb' $session)
        $script:restartGlaze = [bool](Get-YacsDesktopProcess 'glazewm' $session)
        if ($restartYasb) { $script:yasbc = (Get-Command yasbc.exe -CommandType Application).Source }
        if ($restartGlaze) { $script:glazewm = (Get-Command glazewm.exe -CommandType Application).Source }
        $script:desktopStopped = $true
        if ($restartYasb) { Stop-YacsDesktopProcess 'yasb' $yasbc 'stop' $session }
        if ($restartGlaze) { Stop-YacsDesktopProcess 'glazewm' $glazewm 'command wm-exit' $session }
    }
    Set-YacsUpdateResult 'success' "YACS $Tag is installed. Backup saved to $backup"
} catch {
    if ($locked) { Set-YacsUpdateResult 'failed' $_.Exception.Message }
} finally {
    try {
        if ($desktopStopped) {
            $env:YASB_CONFIG_HOME = Join-Path $ConfigRoot 'yasb'
            $env:GLAZEWM_CONFIG_PATH = Join-Path $ConfigRoot 'glazewm/config.yaml'
            if ($restartYasb -and !(Get-YacsDesktopProcess 'yasb' $session)) {
                Start-Process -FilePath $yasbc -ArgumentList 'start' -WindowStyle Hidden
            }
            if ($restartGlaze -and !(Get-YacsDesktopProcess 'glazewm' $session)) {
                Start-Process -FilePath $glazewm -ArgumentList ('start --config "' + $env:GLAZEWM_CONFIG_PATH + '"') -WindowStyle Hidden
            }
        }
    } catch {
        Set-YacsUpdateResult 'failed' "Could not restart the desktop. $($_.Exception.Message)"
    } finally {
        Remove-Item -LiteralPath $zip, "$zip.sha256" -Force -ErrorAction SilentlyContinue
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}
