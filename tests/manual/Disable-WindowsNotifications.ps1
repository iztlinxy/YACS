#Requires -Version 5.1
<#
.SYNOPSIS
Oculta los banners nativos de las aplicaciones registradas sin bloquear su entrega a YACS.
.DESCRIPTION
Ejecuta de nuevo el script cuando una aplicacion nueva empiece a enviar avisos.
-Status solo consulta. -Enable restaura los banners modificados por el script.
No cambia los sonidos, el historial ni las aplicaciones desactivadas.
Si la version anterior desactivo ToastEnabled, lo reactiva para recibir avisos.
#>
[CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Disable')]
param(
    [Parameter(ParameterSetName = 'Enable')][switch]$Enable,
    [Parameter(ParameterSetName = 'Status')][switch]$Status
)

$ErrorActionPreference = 'Stop'
$base = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
$push = "$base\PushNotifications"
$settings = "$base\Notifications\Settings"
$backup = 'YACS_PreviousShowBanner'
$restore = $Enable.IsPresent
$globalOff = (Test-Path -LiteralPath $push) -and ((Get-Item -LiteralPath $push).GetValue('ToastEnabled', 1) -eq 0)
$apps = @(if (Test-Path -LiteralPath $settings) { Get-ChildItem -LiteralPath $settings })
$hidden = 0
$active = 0
$saved = 0
$changed = 0

function Set-VerifiedDword([string]$Path, [string]$Name, [int]$Value) {
    New-ItemProperty -LiteralPath $Path -Name $Name -PropertyType DWord -Value $Value -Force | Out-Null
    if ((Get-ItemPropertyValue -LiteralPath $Path -Name $Name) -ne $Value) {
        throw "No se pudo verificar $Name en $Path."
    }
}

foreach ($app in $apps) {
    $path = $app.PSPath
    $previous = $app.GetValue($backup)
    $banner = $app.GetValue('ShowBanner')
    $enabled = $app.GetValue('Enabled', 1) -ne 0
    if ($null -ne $previous) { $saved++ }
    if ($enabled) {
        $active++
        if ($banner -eq 0) { $hidden++ }
    }
    if ($Status) { continue }

    if ($restore) {
        if ($null -eq $previous -or !$PSCmdlet.ShouldProcess($app.PSChildName, 'Restaurar banner nativo')) { continue }
        # Respeta las preferencias que el usuario haya cambiado despues.
        if ($banner -eq 0) {
            if ($previous -eq 2) {
                Remove-ItemProperty -LiteralPath $path -Name ShowBanner
            } elseif ($previous -eq 1) {
                Set-VerifiedDword $path ShowBanner 1
            } else {
                throw "Respaldo desconocido en $path."
            }
        }
        Remove-ItemProperty -LiteralPath $path -Name $backup
    } else {
        if (!$enabled -or $banner -eq 0) { continue }
        if (!$PSCmdlet.ShouldProcess($app.PSChildName, 'Ocultar solo el banner nativo')) { continue }
        if ($null -eq $previous) {
            # 2 distingue el valor ausente del valor explicito 1.
            $original = if ($null -eq $banner) { 2 } elseif ($banner -eq 1) { 1 } else { throw "ShowBanner desconocido en $path." }
            Set-VerifiedDword $path $backup $original
        }
        Set-VerifiedDword $path ShowBanner 0
    }
    $changed++
}

if ($Status) {
    if ($globalOff) { 'Entrega global desactivada. YACS puede perder avisos.' }
    else { 'Entrega global habilitada en el registro.' }
    "Banners nativos ocultos: $hidden de $active aplicaciones activas. Respaldos de YACS: $saved."
    return
}
if ($globalOff -and $PSCmdlet.ShouldProcess('Windows', 'Reactivar la entrega global de notificaciones')) {
    Set-VerifiedDword $push ToastEnabled 1
}
if ($WhatIfPreference) { return }
"Aplicaciones modificadas: $changed."
if (!$restore) {
    'Para recibir avisos, activa Notifications and action banners en YACS y desactiva No molestar.'
    'Repite el script para aplicaciones nuevas. Usa -Enable para restaurar los banners.'
}
'Si Windows sigue mostrando el estado anterior, cierra la sesion y vuelve a entrar.'
