#Requires -Version 5.1
<#
.SYNOPSIS
Construye el ZIP de YACS y su checksum desde el repositorio.
.PARAMETER Test
Ejecuta las pruebas del paquete y de actualizacion en una carpeta temporal.
#>
[CmdletBinding()]
param([switch]$Test)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$version = (& "$root\Scripts\Get-DotfilesVersion.ps1").Version
$out = Join-Path $root 'dist'
[void][IO.Directory]::CreateDirectory($out)
$zip = Join-Path $out "YACS-v$version.zip"
$paletteEntry = 'yasb/services/wallpapers/Read-WallpaperPalette.exe'
$updaterEntry = 'yasb/services/updates/UpdaterHost.exe'
$wallhavenEntry = 'yasb/services/wallhaven/WallhavenClient.exe'

# Only tracked runtime files. Never include local .env, logs, or maintenance tools.
$tracked = git -C $root ls-files -- yasb glazewm/config.yaml version.json Scripts LICENSE docs/licenses
if ($LASTEXITCODE -ne 0) { throw 'Se necesita un repositorio Git.' }
$requiredFiles = @(
    'version.json', 'Scripts/Get-DotfilesVersion.ps1', 'Scripts/Set-DotfilesEnvironment.ps1',
    'Scripts/Update-Yacs.ps1',
    'Scripts/Build-Updater.ps1', 'yasb/services/updates/UpdaterHost.cs',
    'Scripts/Build-Wallhaven.ps1', 'yasb/services/wallhaven/WallhavenClient.cs',
    'glazewm/config.yaml', 'yasb/config.yaml', 'yasb/settings/Desktop.qml',
    'yasb/settings/Typography.qml', 'yasb/settings/Symbols.qml',
    'yasb/fonts/GoogleSansFlex/GoogleSansFlex.ttf', 'yasb/fonts/GoogleSansFlex/OFL.txt',
    'yasb/fonts/GoogleSansFlex/TRADEMARKS.md', 'yasb/fonts/Rubik.ttf', 'yasb/fonts/Rubik-OFL.txt',
    'yasb/fonts/CaskaydiaCoveNerdFont-Regular.ttf', 'yasb/fonts/CaskaydiaCove-OFL.txt',
    'yasb/fonts/NerdFonts-LICENSE.txt', 'yasb/fonts/MaterialSymbolsRounded.ttf',
    'yasb/fonts/MaterialSymbolsRounded-LICENSE.txt',
    'LICENSE', 'docs/licenses/GPL-3.0.txt', 'docs/licenses/notices.md'
)
$files = @($tracked | Where-Object {
    if ($_ -match '(^|/)\.env($|\.)') { return $false }
    $_ -cin $requiredFiles -or
    $_ -cmatch '^yasb/(components|layouts|modules|services|settings|themes|widgets)/(.+\.(qml|js|svg)|(.+/)?qmldir)$' -or
    $_ -cmatch '^yasb/services/(?:[^/]+/)*[^/]+\.ps1$'
})
foreach ($required in $requiredFiles) {
    if ($required -cnotin $files) { throw "Falta $required" }
}

$paletteReader = & "$PSScriptRoot\Build-WallpaperPalette.ps1" -OutputPath (Join-Path $out 'Read-WallpaperPalette.exe')
$updaterHost = & "$root\Scripts\Build-Updater.ps1" -OutputPath (Join-Path $out 'UpdaterHost.exe')
$wallhavenClient = & "$root\Scripts\Build-Wallhaven.ps1" -OutputPath (Join-Path $out 'WallhavenClient.exe')
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$stream = [IO.File]::Open($zip, [IO.FileMode]::Create)
try {
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $inventory = [ordered]@{}
        foreach ($name in $files) {
            $path = Join-Path $root $name
            if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "No se admiten enlaces en el paquete: $name"
            }
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $path, $name)
            $inventory[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        }
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $paletteReader, $paletteEntry)
        $inventory[$paletteEntry] = (Get-FileHash -LiteralPath $paletteReader -Algorithm SHA256).Hash
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $updaterHost, $updaterEntry)
        $inventory[$updaterEntry] = (Get-FileHash -LiteralPath $updaterHost -Algorithm SHA256).Hash
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $wallhavenClient, $wallhavenEntry)
        $inventory[$wallhavenEntry] = (Get-FileHash -LiteralPath $wallhavenClient -Algorithm SHA256).Hash
        $entry = $archive.CreateEntry('.yacs-package.json')
        $writer = [IO.StreamWriter]::new($entry.Open(), [Text.UTF8Encoding]::new($false))
        try { $writer.Write((@{ format = 1; version = $version; files = $inventory } | ConvertTo-Json -Depth 4)) }
        finally { $writer.Dispose() }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }

$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
"$hash  $([IO.Path]::GetFileName($zip))" | Set-Content -LiteralPath "$zip.sha256" -Encoding ASCII

if ($Test) {
    & "$root\tests\wallpapers\test_wallpaper.ps1" -Runner $paletteReader
    & "$root\tests\wallpapers\test_wallhaven.ps1" -Runner $wallhavenClient
    & "$root\tests\updates\test_updater_host.ps1" -HostPath $updaterHost
    # This test loads the .NET Framework updater assembly. Use its matching CLR
    # even when Build-Release is invoked from PowerShell 7 (including GitHub CI).
    $frameworkShell = Join-Path $env:WINDIR 'System32/WindowsPowerShell/v1.0/powershell.exe'
    & $frameworkShell -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "$root\tests\updates\test_update.ps1" -Package $zip -NativeHost $updaterHost
    if ($LASTEXITCODE -ne 0) { throw 'The updater package tests failed.' }
}
Write-Output $zip

