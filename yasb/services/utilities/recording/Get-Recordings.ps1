param(
    [string]$ObsRoot = (Join-Path $env:APPDATA 'obs-studio'),
    [string]$Videos = [Environment]::GetFolderPath('MyVideos')
)

[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

function Read-ObsIni([string]$Path) {
    $sections = @{}
    $section = $null
    foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction SilentlyContinue) {
        if ($line -match '^\s*\[([^\]]+)\]\s*$') {
            $section = $matches[1]
            $sections[$section] = @{}
        } elseif ($section -and $line -match '^\s*([^=;#]+?)\s*=\s*(.*?)\s*$') {
            $sections[$section][$matches[1]] = $matches[2]
        }
    }
    return $sections
}

$profile = foreach ($file in 'user.ini', 'global.ini') {
    $settings = Read-ObsIni (Join-Path $ObsRoot $file)
    if ($settings.Basic.ProfileDir) { $settings.Basic.ProfileDir; break }
}
$obsDirectory = $Videos
if ($profile -and $profile -notin '.', '..' -and [IO.Path]::GetFileName($profile) -eq $profile) {
    $settings = Read-ObsIni (Join-Path $ObsRoot "basic/profiles/$profile/basic.ini")
    $configured = if ($settings.Output.Mode -eq 'Advanced') {
        if ($settings.AdvOut.RecType -eq 'FFmpeg') { $settings.AdvOut.FFFilePath }
        else { $settings.AdvOut.RecFilePath }
    } else {
        $settings.SimpleOutput.FilePath
    }
    if ($configured -and [IO.Path]::IsPathRooted($configured)) { $obsDirectory = $configured }
}

$directories = @($obsDirectory, $(if ($Videos) { Join-Path $Videos 'Screen Recordings' })) |
    Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } |
    ForEach-Object { (Resolve-Path -LiteralPath $_).Path } | Sort-Object -Unique
$formats = '.mp4', '.mkv', '.mov', '.webm', '.flv', '.ts', '.avi', '.m4v'
$files = foreach ($directory in $directories) {
    Get-ChildItem -LiteralPath $directory -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -in $formats }
}
$recordings = @($files | Where-Object { $_ } | Sort-Object LastWriteTimeUtc -Descending |
    Select-Object -First 50 | ForEach-Object { @{ name = $_.BaseName; url = [Uri]::new($_.FullName).AbsoluteUri } })
ConvertTo-Json -InputObject @{ recordings = $recordings } -Compress
