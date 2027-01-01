#Requires -Version 5.1
[CmdletBinding()]
param([string]$Runner)

$ErrorActionPreference = 'Stop'
$folder = Join-Path ([IO.Path]::GetTempPath()) ('opencode\wallpaper-tests-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($folder)
if (!$Runner) {
    $Runner = & "$PSScriptRoot\..\..\Scripts\build\Build-WallpaperPalette.ps1" -OutputPath (Join-Path $folder 'Read-WallpaperPalette.exe')
}
Add-Type -AssemblyName System.Drawing
$solidColors = @('Red', 'Yellow', 'Lime', 'Cyan', 'Blue', 'Magenta')
$roles = @('frame', 'surface', 'lowest', 'low', 'card', 'control', 'hover', 'selection',
    'pressed', 'accent', 'secondary', 'text', 'muted', 'ink', 'outline', 'divider')
$paletteImage = Join-Path $folder 'palette & $.png'
$complementaryImage = Join-Path $folder 'complementary.png'
$monochromeImage = Join-Path $folder 'monochrome.png'
$transparentImage = Join-Path $folder 'transparent.png'
$bitmap = [Drawing.Bitmap]::new(160, 120)
try {
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.Clear([Drawing.Color]::Red)
        $graphics.FillRectangle([Drawing.Brushes]::Blue, 110, 0, 50, 120)
        $bitmap.Save($paletteImage)
        foreach ($color in $solidColors) {
            $graphics.Clear([Drawing.Color]::FromName($color))
            $bitmap.Save((Join-Path $folder "$color.png"))
        }
        $graphics.Clear([Drawing.Color]::Gray)
        $bitmap.Save($monochromeImage)
        # Sixteen neutral bands and a single coloured pixel at the far corner.
        for ($i = 0; $i -lt 16; $i++) {
            $v = 17 * $i
            $brush = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb($v, $v, $v))
            try { $graphics.FillRectangle($brush, 0, 0, 160 - 10 * $i, 120) }
            finally { $brush.Dispose() }
        }
        $bitmap.SetPixel(159, 119, [Drawing.Color]::Red)
        $bitmap.Save((Join-Path $folder "bands.png"))
        $graphics.Clear([Drawing.Color]::Transparent)
        $bitmap.Save($transparentImage)
    } finally { $graphics.Dispose() }
} finally { $bitmap.Dispose() }
$bitmap = [Drawing.Bitmap]::new(3, 1)
try {
    $primary = [Drawing.ColorTranslator]::FromHtml('#f45535')
    $bitmap.SetPixel(0, 0, $primary)
    $bitmap.SetPixel(1, 0, $primary)
    $bitmap.SetPixel(2, 0, [Drawing.ColorTranslator]::FromHtml('#06d6d3'))
    $bitmap.Save($complementaryImage)
} finally { $bitmap.Dispose() }
# Related tones compete with saturated blue pixels.
$seedCases = @{
    mutedArea = @('#806050', '#806050', '#806050')
    boundary = @('#ff3c00', '#ff4400', '#ff4000')
    wraparound = @('#ff001a', '#ff1a00', '#ff0d0d')
}
foreach ($name in $seedCases.Keys) {
    $area = if ($name -eq 'mutedArea') { 9 } else { 6 }
    $bitmap = [Drawing.Bitmap]::new(10, 1)
    try {
        for ($x = 0; $x -lt 10; $x++) {
            $hex = if ($x -lt 3) { $seedCases[$name][0] } elseif ($x -lt $area) { $seedCases[$name][1] } else { '#0000ff' }
            $bitmap.SetPixel($x, 0, [Drawing.ColorTranslator]::FromHtml($hex))
        }
        $bitmap.Save((Join-Path $folder "$name.png"))
    } finally { $bitmap.Dispose() }
}
$cache = Join-Path $folder 'Microsoft\Windows\Themes'
[void][IO.Directory]::CreateDirectory($cache)
[IO.File]::Copy($paletteImage, (Join-Path $cache 'TranscodedWallpaper'))
$unsupportedImage = Join-Path $folder 'unsupported.webp'
[IO.File]::WriteAllText($unsupportedImage, 'Not a decodable image')

function Get-Luminance([string]$Hex) {
    $channels = foreach ($offset in 1, 3, 5) {
        $value = [Convert]::ToInt32($Hex.Substring($offset, 2), 16) / 255
        if ($value -le 0.04045) { $value / 12.92 }
        else { [Math]::Pow(($value + 0.055) / 1.055, 2.4) }
    }
    return $channels[0] * 0.2126 + $channels[1] * 0.7152 + $channels[2] * 0.0722 + 0.05
}

$reference = @{
    dark = '#601010,#351c1a,#603531,#723e39,#693a35,#ffaba1,#d39da6,#6e5855'
    light = '#fad5cf,#fef7f6,#f7e6e3,#fcbfb5,#eeb5ac,#8a1e15,#803e4f,#aa918d'
}
foreach ($mode in @('missing-file', 'palette', 'monochrome', 'transparent', 'bands', 'cached-palette', 'complementary') + $solidColors + @($seedCases.Keys)) {
    $start = [Diagnostics.ProcessStartInfo]::new($Runner)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.EnvironmentVariables['APPDATA'] = $folder
    $path = switch ($mode) {
        'palette' { $paletteImage }
        'cached-palette' { $unsupportedImage }
        'missing-file' { Join-Path $folder 'missing & $.png' }
        default { Join-Path $folder "$mode.png" }
    }
    $start.Arguments = '"' + $path + '"'
    $process = [Diagnostics.Process]::Start($start)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit(30000)) { $process.Kill(); throw 'Wallpaper test timed out.' }
        $expected = if ($mode -eq 'missing-file') { 1 } else { 0 }
        if ($process.ExitCode -ne $expected) { throw "Unexpected exit: $($stdout.Result) $($stderr.Result)" }
        $output = $stdout.Result.Trim()
        if ($mode -in 'missing-file', 'transparent') {
            if ($output) { throw "Unexpected palette for $mode. $output" }
            continue
        }
        $palettes = ConvertFrom-Json $output
        if ($mode -eq "bands" -and (!$palettes.extracted -or $palettes.colors.Count -ne 17 -or
            $palettes.colors[-1] -ne "#ff0000" -or $palettes.dark.lowest -ne "#000000" -or
            $palettes.light.lowest -ne "#ffffff")) { throw "Full-image histogram or tone ordering failed." }
        if ($seedCases.ContainsKey($mode) -and $palettes.analysis.seed -ne $seedCases[$mode][2]) {
            throw "Unexpected dominant colour for $mode. $($palettes.analysis.seed)"
        }
        if ($mode -eq 'monochrome' -and ($palettes.analysis.flavour -ne 'neutral' -or !$palettes.analysis.dark)) {
            throw 'Expected automatic neutral/dark for gray.'
        }
        if ($mode -eq 'Yellow' -and ($palettes.analysis.flavour -ne 'tonalspot' -or $palettes.analysis.dark -or $palettes.analysis.seed -ne '#ffff00')) {
            throw 'Expected automatic tonalspot/light for yellow.'
        }
        foreach ($theme in 'dark', 'light') {
            $palette = $palettes.$theme
            foreach ($role in $roles) {
                $color = $palette.$role
                if ($color -cnotmatch '^#[0-9a-f]{6}$') { throw "Invalid $theme.$role for $mode." }
                if ($mode -eq 'monochrome' -and $color -notmatch '^#([0-9a-f]{2})\1\1$') {
                    throw "Expected a neutral $theme.$role for the monochrome image."
                }
            }
            if ($mode -in 'palette', 'cached-palette') {
                $sample = ($palette.frame, $palette.surface, $palette.card, $palette.selection,
                    $palette.pressed, $palette.accent, $palette.secondary, $palette.divider) -join ','
                if ($sample -cne $reference[$theme]) { throw "Unexpected $theme palette for $mode. $sample" }
            }
            $text = Get-Luminance $palette.text
            foreach ($role in 'frame', 'surface', 'card', 'selection', 'pressed', 'accent') {
                $background = Get-Luminance $palette.$role
                $foreground = if ($role -eq 'accent') { Get-Luminance $palette.ink } else { $text }
                if ([Math]::Max($background, $foreground) / [Math]::Min($background, $foreground) -lt 4.5) {
                    throw "Low contrast for $theme.$role in $mode"
                }
            }
            if ($theme -eq 'light') {
                $previous = 1.05
                foreach ($role in 'surface', 'card', 'control', 'hover', 'selection', 'pressed') {
                    $current = Get-Luminance $palette.$role
                    if ($current -ge $previous) { throw "Light $role does not stand out from the preceding surface in $mode." }
                    $previous = $current
                }
                if ($previous / (Get-Luminance $palette.muted) -lt 4.5 -or
                    $previous / (Get-Luminance $palette.accent) -lt 4.5 -or
                    (Get-Luminance $palette.selection) / (Get-Luminance $palette.secondary) -lt 4.5) {
                    throw "Low contrast for accent or secondary text in the light interaction states in $mode."
                }
            }
        }
        if ($mode -eq 'complementary') {
            $sample = "$($palettes.dark.pressed),$($palettes.dark.secondary)"
            if ($sample -cne '#6d3f34,#d0a389') { throw "Unexpected colours for complementary hues. $sample" }
        }
    } finally { $process.Dispose() }
}
Write-Output 'OK - dark and light palettes, contrast, transparency, Explorer cache fallback, and missing image handling'
