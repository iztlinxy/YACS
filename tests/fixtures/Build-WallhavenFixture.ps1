#Requires -Version 5.1
param([Parameter(Mandatory)][string]$OutputPath)
$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'yasb/services/wallhaven/WallhavenClient.cs'
$fixtureSource = Join-Path $PSScriptRoot 'WallhavenFixture.cs'
$compiler = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $compiler /nologo /target:exe /main:WallhavenFixture /platform:x64 /optimize+ /codepage:65001 /r:System.Web.Extensions.dll /r:System.Drawing.dll "/out:$OutputPath" $source $fixtureSource
if ($LASTEXITCODE -ne 0) { throw 'Could not compile the Wallhaven fixture.' }
$OutputPath
