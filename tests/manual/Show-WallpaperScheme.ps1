# SPDX-License-Identifier: GPL-3.0-only
# Generate a standalone comparison without changing desktop settings.
param([string]$Path, [string]$OutputPath = (Join-Path $env:TEMP 'YACS-WallpaperScheme.html'))
$ErrorActionPreference = 'Stop'
$palette = @(& "$PSScriptRoot/Show-WallpaperPalette.ps1" -Path $Path -NoWindow)
function Get-Luminance($hex) {
    $rgb = foreach ($offset in 1,3,5) {
        $v = [Convert]::ToInt32($hex.Substring($offset,2),16) / 255
        if ($v -le 0.04045) { $v / 12.92 } else { [Math]::Pow(($v + 0.055)/1.055,2.4) }
    }
    0.2126*$rgb[0] + 0.7152*$rgb[1] + 0.0722*$rgb[2]
}
$tones = @($palette.Hex | Sort-Object { Get-Luminance $_ })
function Get-Ink($background, $preferred) {
    $a = (Get-Luminance $background) + 0.05
    $b = (Get-Luminance $preferred) + 0.05
    if ([Math]::Max($a/$b,$b/$a) -ge 4.5) { return $preferred }
    foreach ($tone in $tones[0], $tones[-1]) {
        $b = (Get-Luminance $tone) + 0.05
        if ([Math]::Max($a/$b,$b/$a) -ge 4.5) { return $tone }
    }
    if ($a/0.05 -ge 4.5) { return '#000000' }
    '#FFFFFF'
}
function New-Preview($name, $colors) {
    $roles = [ordered]@{}
    $indices = [ordered]@{lowest=0; surface=1; frame=2; low=3; card=4; control=6; hover=7; pressed=8; selection=9; divider=10; outline=12; secondary=16; muted=18; accent=19; text=21}
    foreach ($key in $indices.Keys) {
        $roles[$key] = $colors[[int]($indices[$key]*($colors.Count-1)/21)]
    }
    $roles.ink = Get-Ink $roles.accent $roles.lowest
    $roles.text = Get-Ink $roles.card $roles.text
    $roles.muted = Get-Ink $roles.card $roles.muted
    $roles.secondary = Get-Ink $roles.control $roles.secondary
    $css = foreach ($k in $roles.Keys) { "--${k}:$($roles[$k]);" }
    $keys = foreach ($k in $roles.Keys) {
        "<div><i style='background:var(--$k)'></i>$k <code>$($roles[$k])</code></div>"
    }
@"
<section style="$css">
<header><b>YACS &nbsp; / &nbsp; $name</b><span>● &nbsp; ○ &nbsp; ○</span></header>
<article>
<small>CONTROLES RÁPIDOS</small>
<h2>Escritorio</h2>
<div class="tiles"><strong>◉ &nbsp; Wi-Fi</strong><span>◇ &nbsp; Bluetooth</span></div>
<p>Brillo <b>68 %</b></p><div class="track"></div>
</article>
<details><summary>Ver los 16 roles</summary><aside>$keys</aside></details>
</section>
"@
}
$dark = New-Preview 'Oscuro' $tones
[array]::Reverse($tones)
$light = New-Preview 'Claro' $tones
$chips = foreach ($item in $palette) {
    "<div><div class='chip' style='background:$($item.Hex)'></div><code>$($item.Hex)</code><br>$('{0:N2}' -f $item.Percent) %</div>"
}
@"
<!doctype html><html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>YACS · Paleta del fondo</title>
<style>
*{box-sizing:border-box}body{background:#171717;color:#fafafa;font:16px 'Segoe UI',sans-serif;margin:5vh auto;padding:0 4%;max-width:1200px}
h1,h2{font-weight:550;letter-spacing:-.04em}h1{font-size:clamp(30px,4vw,48px);margin:8px 0 28px}
main,.tiles,aside{display:grid;grid-template-columns:repeat(2,1fr);gap:16px}
section{background:var(--surface);color:var(--text);border:6px solid var(--frame);border-radius:26px;overflow:hidden}
header,p{display:flex;justify-content:space-between}header{background:var(--frame);padding:14px 22px}
article{margin:22px;background:var(--card);border-radius:20px;padding:24px}
small,summary,p{color:var(--muted)}small{letter-spacing:.14em;font-size:11px}
h2{margin:6px 0 20px;font-size:28px}.tiles>*{padding:16px;border-radius:24px;background:var(--control);color:var(--secondary)}
.tiles strong{background:var(--accent);color:var(--ink)}p{margin:26px 0 10px}
.track{height:10px;border-radius:9px;background:linear-gradient(to right,var(--accent) 68%,var(--control) 68%)}
details{margin:22px}summary{cursor:pointer}aside{font-size:14px;margin-top:16px}
i{display:inline-block;width:14px;height:14px;border-radius:50%;margin-right:5px;border:1px solid var(--outline)}
code{font-size:13px}aside code{float:right}footer{display:grid;grid-template-columns:repeat(11,1fr);gap:16px 6px;color:#bbb;font-size:13px}
.chip{height:52px;border-radius:10px;margin-bottom:6px}footer code{color:white}h3{margin-top:32px}
@media(max-width:850px){main{grid-template-columns:1fr}footer{grid-template-columns:repeat(auto-fit,minmax(72px,1fr))}}
@media(max-width:480px){aside,.tiles{grid-template-columns:1fr}article{margin:10px;padding:14px}}
</style>
<small style="color:#bbb">YACS &nbsp; / &nbsp; PRUEBA MANUAL</small><h1>Colores del fondo</h1>
<main>$dark $light</main>
<h3>Tonos predominantes · $($palette.Count)</h3><footer>$chips</footer>
</html>
"@ | Set-Content -LiteralPath $OutputPath -Encoding UTF8
Get-Item -LiteralPath $OutputPath

