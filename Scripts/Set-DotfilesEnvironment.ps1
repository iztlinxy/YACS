#Requires -Version 5.1
<#
.SYNOPSIS
Configura las rutas de YASB y GlazeWM para el usuario actual.
.DESCRIPTION
La carpeta seleccionada debe contener yasb\config.yaml y glazewm\config.yaml.
Guarda YASB_CONFIG_HOME como carpeta y GLAZEWM_CONFIG_PATH como archivo.
Las variables se aplican al usuario y al proceso de PowerShell actual.
.EXAMPLE
.\Scripts\Set-DotfilesEnvironment.ps1
Solicita la carpeta raiz; Enter selecciona la carpeta que contiene Scripts.
.EXAMPLE
.\Scripts\Set-DotfilesEnvironment.ps1 -ConfigRoot 'D:\Mis dotfiles' -WhatIf
Valida las configuraciones y muestra los cambios sin guardar variables.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$ConfigRoot
)

if ($env:OS -ne 'Windows_NT') {
    throw 'Este script solo se puede ejecutar en Windows.'
}

if ([string]::IsNullOrWhiteSpace($ConfigRoot)) {
    $defaultRoot = Split-Path -Parent $PSScriptRoot
    $ConfigRoot = Read-Host "Carpeta que contiene yasb y glazewm [${defaultRoot}]"
    if ([string]::IsNullOrWhiteSpace($ConfigRoot)) {
        $ConfigRoot = $defaultRoot
    }
}

# Acepta rutas pegadas entre comillas y nombres con espacios o corchetes.
$ConfigRoot = [Environment]::ExpandEnvironmentVariables($ConfigRoot.Trim().Trim('"'))
$resolvedRoot = Resolve-Path -LiteralPath $ConfigRoot -ErrorAction Stop
if ($resolvedRoot.Provider.Name -ne 'FileSystem' -or
    -not (Test-Path -LiteralPath $resolvedRoot.ProviderPath -PathType Container)) {
    throw 'Selecciona una carpeta del sistema de archivos.'
}

$yasbDirectory = Join-Path -Path $resolvedRoot.ProviderPath -ChildPath 'yasb'
$yasbConfig = Join-Path -Path $yasbDirectory -ChildPath 'config.yaml'
$glazeWmConfig = Join-Path -Path $resolvedRoot.ProviderPath -ChildPath 'glazewm\config.yaml'

# Comprueba ambas rutas antes de modificar cualquier variable.
foreach ($configFile in @($yasbConfig, $glazeWmConfig)) {
    if (-not (Test-Path -LiteralPath $configFile -PathType Leaf)) {
        throw "No se encontro la configuracion: $configFile"
    }
}

$variables = [ordered]@{
    YASB_CONFIG_HOME = $yasbDirectory
    GLAZEWM_CONFIG_PATH = $glazeWmConfig
}

foreach ($entry in $variables.GetEnumerator()) {
    Write-Host "$($entry.Key) = $($entry.Value)"
}

if ($PSCmdlet.ShouldProcess($resolvedRoot.ProviderPath,
    'Guardar las variables de YASB y GlazeWM para el usuario y el proceso actual')) {
    foreach ($entry in $variables.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'User')
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }

    Write-Host 'Variables guardadas. No se requieren permisos de administrador.'
    Write-Host 'Reinicia YASB y GlazeWM desde esta terminal o desde una terminal nueva.'
    Write-Host 'Las otras terminales y aplicaciones abiertas conservan sus variables anteriores.'
}
