#Requires -Version 5.1
# Compatibility entry point: older ZIP updaters require this path in the inventory.
# Installation, validation and rollback are implemented only in UpdaterHost.cs.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$ConfigRoot, [Parameter(Mandatory)][string]$Tag, [string]$ResultPath)
$ErrorActionPreference = 'Stop'
$hostPath = Join-Path $ConfigRoot 'yasb/services/updates/UpdaterHost.exe'
if (!(Test-Path -LiteralPath $hostPath -PathType Leaf)) {
    throw 'The compiled update host is missing. Re-extract the complete YACS release ZIP.'
}
$arguments = @('--root', $ConfigRoot, '--tag', $Tag)
if ($ResultPath) { $arguments += @('--result', $ResultPath) }
& $hostPath @arguments
if ($LASTEXITCODE -ne 0) { throw 'The compiled update host could not start.' }
