#Requires -Version 5.1
[CmdletBinding()]
param([string]$OutputPath)
$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path -Parent $PSScriptRoot) 'yasb/services/updates/UpdaterHost.cs'
if (!$OutputPath) { $OutputPath = Join-Path (Split-Path -Parent $source) 'UpdaterHost.exe' }
$OutputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
$compiler = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $compiler /nologo /target:exe /platform:x64 /optimize+ /codepage:65001 /r:System.Web.Extensions.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll "/out:$OutputPath" $source
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the YACS update host.' }
$OutputPath
