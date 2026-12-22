#Requires -Version 5.1
<#
.SYNOPSIS
Consulta la version local de YACS sin depender de Git ni de la red.
.PARAMETER ConfigRoot
Carpeta que contiene version.json. Por defecto se usa la raiz de esta copia.
#>
[CmdletBinding()]
param(
    [string]$ConfigRoot = (Split-Path -Parent $PSScriptRoot)
)

$path = Join-Path -Path $ConfigRoot -ChildPath 'version.json' -ErrorAction Stop
try {
    $json = Get-Content -LiteralPath $path -Raw -Encoding UTF8 -ErrorAction Stop
    $manifest = ConvertFrom-Json -InputObject $json -ErrorAction Stop
} catch {
    throw "No se pudo leer '$path'. $($_.Exception.Message)"
}

if ($json.TrimStart() -notmatch '^\{' -or $manifest.name -isnot [string] -or $manifest.name -cne 'YACS') {
    throw "Se esperaba un manifiesto de YACS en '$path'."
}

$number = '(?:0|[1-9][0-9]*)'
$pattern = "\A$number\.$number\.$number(?<beta>-beta\.[1-9][0-9]*)?\z"
if ($manifest.version -isnot [string] -or $manifest.version -cnotmatch $pattern) {
    throw "Version invalida en '$path'. Usa el formato 0.1.0 o 0.1.0-beta.1."
}

[pscustomobject]@{
    Name = $manifest.name
    Version = $manifest.version
    Channel = if ($Matches.ContainsKey('beta')) { 'beta' } else { 'stable' }
}
