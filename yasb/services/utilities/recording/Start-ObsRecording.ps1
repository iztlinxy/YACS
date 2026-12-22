# Start a recording in a fresh OBS instance. An existing instance is controlled over WebSocket.
$ErrorActionPreference = 'Stop'

if (Get-Process -Name obs64 -ErrorAction SilentlyContinue) { exit 2 }

$executable = @(
    $env:OBS_EXECUTABLE
    (Join-Path $env:ProgramFiles 'obs-studio/bin/64bit/obs64.exe')
    (Get-Command obs64.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
if (!$executable) { exit 3 }

try {
    $executable = (Resolve-Path -LiteralPath $executable).Path
    Start-Process -FilePath $executable -WorkingDirectory ([IO.Path]::GetDirectoryName($executable)) `
        -ArgumentList '--startrecording' -WindowStyle Normal
    exit 0
} catch {
    exit 4
}
