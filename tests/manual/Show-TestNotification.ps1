#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateNotNullOrEmpty()][string]$Title = 'Prueba YACS',
    [string]$Body = 'Comprueba el banner, la posición y la expansión.',
    [ValidateRange(0, 60)][int]$DelaySeconds = 0
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($Title)) { throw 'El título no puede estar vacío.' }
if (!$PSCmdlet.ShouldProcess('YACS', 'Mostrar un aviso interno de prueba')) { return }
if (!(Get-Process -Name yasb -ErrorAction SilentlyContinue)) {
    throw 'YASB no está en ejecución. Inícialo antes de enviar la prueba.'
}
if ($DelaySeconds) { Start-Sleep -Seconds $DelaySeconds }
$folder = Join-Path $env:LOCALAPPDATA 'YASB/data/IztliDots'
[void][IO.Directory]::CreateDirectory($folder)
$request = Join-Path $folder 'notice-test.json'
$payload = @{ title = $Title; body = $Body; time = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() } | ConvertTo-Json -Compress
[IO.File]::WriteAllText($request, $payload, [Text.UTF8Encoding]::new($false))
Write-Output 'Solicitud enviada. Activa Settings > Panels > Level indicators > Listen for test notices en YACS para recibirla en los próximos 30 segundos.'
