#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$reader = Join-Path $PSScriptRoot '..\..\Scripts\Get-DotfilesVersion.ps1'
$local = & $reader
if ($local.Name -cne 'YACS' -or !$local.Version) {
    throw 'No se pudo identificar la copia local.'
}

$folder = Join-Path ([IO.Path]::GetTempPath()) "YACS test [$([guid]::NewGuid())]"
$file = Join-Path $folder 'version.json'
[void][IO.Directory]::CreateDirectory($folder)
try {
    foreach ($invalid in @(
        $null, '', '{', '{}', '{"name":"Other","version":"1.0.0"}',
        '[{"name":"YACS","version":"1.0.0"}]', '{"name":"YACS","version":1}',
        '{"name":"YACS","version":"v1.0.0"}', '{"name":"YACS","version":"01.2.3"}',
        '{"name":"YACS","version":"1.2"}', '{"name":"YACS","version":"1.2.3-beta.0"}'
    )) {
        if ($null -ne $invalid) { [IO.File]::WriteAllText($file, $invalid) }
        try {
            & $reader -ConfigRoot $folder
        } catch {
            continue
        }
        throw "Se acepto un manifiesto invalido: $invalid"
    }

    foreach ($version in @('0.10.0', '1.2.3-beta.12')) {
        $json = @{ name = 'YACS'; version = $version } | ConvertTo-Json
        [IO.File]::WriteAllText($file, $json)
        $result = & $reader -ConfigRoot $folder
        $expected = if ($version -eq '0.10.0') { 'stable' } else { 'beta' }
        if ($result.Version -cne $version -or $result.Channel -cne $expected) {
            throw "Resultado inesperado para $version"
        }
    }
} finally {
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
    Remove-Item -LiteralPath $folder
}
Write-Output "OK - YACS $($local.Version) ($($local.Channel))"
