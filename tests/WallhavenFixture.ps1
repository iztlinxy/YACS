#Requires -Version 5.1
param([string]$Fixture, [string]$Operation)
$ErrorActionPreference = 'Stop'
$requestedOperation = $Operation
. "$PSScriptRoot/../yasb/services/wallhaven/Wallhaven.ps1"
$Operation = $requestedOperation
function Invoke-WallhavenRequest([string]$Uri, [string]$OutFile, [int]$TimeoutSec = 25, [long]$MaximumBytes = 50MB) {
    # Same transfer boundary as the C# delegate: no curl setup in either fixture.
    $source = if ($uri.StartsWith('https://wallhaven.cc/api/v1/search?')) { 'search.json' }
        elseif ($uri.StartsWith('https://wallhaven.cc/api/v1/w/')) { 'detail.json' }
        elseif ($uri.StartsWith('https://w.wallhaven.cc/')) { 'payload.bin' } else { 'preview.jpg' }
    [IO.File]::Copy((Join-Path $Fixture $source), $OutFile, $true)
}
$Id = 'abc123'
$Query = 'space & sky + "blue"'
$Resolution = '1920x1080'
$Categories = '100'
$Sorting = 'relevance'
$Page = 2
$Destination = Join-Path $Fixture $(if ($Operation -eq 'Thumbnail') { 'cache' } else { 'downloads' })
Invoke-Wallhaven
