#Requires -Version 5.1
[CmdletBinding()]
param([string]$OutputPath)

$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'yasb\services\wallpapers'
if (!$OutputPath) { $OutputPath = Join-Path $source 'Read-WallpaperPalette.exe' }
$OutputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)

$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
$references = @('/r:System.Drawing.dll', '/r:System.Web.Extensions.dll', '/r:System.Xaml.dll',
    "/r:$framework\WPF\WindowsBase.dll", "/r:$framework\WPF\PresentationCore.dll")
& "$framework\csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /codepage:65001 @references "/out:$OutputPath" "$source\Read-WallpaperPalette.cs"
if ($LASTEXITCODE -ne 0) { throw 'No se pudo compilar Read-WallpaperPalette.exe.' }
Write-Output $OutputPath
