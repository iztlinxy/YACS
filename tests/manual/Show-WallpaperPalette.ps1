# SPDX-License-Identifier: GPL-3.0-only
# Run without arguments for the desktop wallpaper, or pass an image path.
# -NoWindow returns the same palette as PowerShell objects.
param(
    [Parameter(Position=0)][string]$Path,
    [ValidateRange(1, 32)][int]$Count = 22,
    [switch]$NoWindow
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
if (-not ('ManualWallpaperHistogram' -as [type])) {
    $refs = if ($PSVersionTable.PSEdition -eq 'Core') { 'System.Drawing.Common', 'System.Drawing.Primitives', 'System.Runtime.InteropServices', 'System.Private.Windows.Core', 'System.Private.Windows.GdiPlus' } else { 'System.Drawing' }
    Add-Type -ReferencedAssemblies $refs -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class ManualWallpaperHistogram {
    public static long[,] Read(Bitmap image) {
        // Bin by the four high bits of each RGB channel. Keep exact channel sums.
        var bins = new long[4096, 4];
        var row = new byte[image.Width * 4];
        var data = image.LockBits(new Rectangle(0, 0, image.Width, image.Height),
                                  ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        try {
            for (int y = 0; y < image.Height; y++) {
                Marshal.Copy(IntPtr.Add(data.Scan0, y * data.Stride), row, 0, row.Length);
                for (int i = 0; i < row.Length; i += 4) {
                    if (row[i+3] == 0) continue;
                    int b = row[i], g = row[i+1], r = row[i+2];
                    int k = ((r >> 4) << 8) | (g & 240) | (b >> 4);
                    bins[k,0]++;
                    bins[k,1] += r;
                    bins[k,2] += g;
                    bins[k,3] += b;
                }
            }
        } finally { image.UnlockBits(data); }
        return bins;
    }
}
"@
}

if (!$Path) {
    $Path = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper
    if (!$Path -or !(Test-Path -LiteralPath $Path -PathType Leaf)) {
        $Path = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper'
    }
}
$file = Get-Item -LiteralPath $Path
$bitmap = [Drawing.Bitmap]::new($file.FullName)
$form = $null
try {
    $bins = [ManualWallpaperHistogram]::Read($bitmap)
    $total = 0L
    $groups = for ($i = 0; $i -lt 4096; $i++) {
        $n = $bins[$i,0]
        if (!$n) { continue }
        $total += $n
        [pscustomobject]@{
            Hex = '#{0:X2}{1:X2}{2:X2}' -f [int]($bins[$i,1]/$n), [int]($bins[$i,2]/$n), [int]($bins[$i,3]/$n)
            Pixels = $n
        }
    }
    if (!$total) { throw 'La imagen es completamente transparente.' }
    $palette = $groups | Sort-Object Pixels -Descending | Select-Object -First $Count -Property Hex, Pixels,
        @{Name='Percent'; Expression={100.0 * $_.Pixels / $total}}
    if ($NoWindow) { return $palette }

    $form = [Windows.Forms.Form]::new()
    $form.Text = "Paleta | $($file.Name) | $($bitmap.Width) x $($bitmap.Height) | $total pixeles visibles"
    $form.ClientSize = [Drawing.Size]::new(980, 580)
    $form.StartPosition = 'CenterScreen'
    $form.BackColor = [Drawing.Color]::FromArgb(24,24,28)
    $preview = [Windows.Forms.PictureBox]::new()
    $preview.Dock = 'Fill'
    $preview.SizeMode = 'Zoom'
    $preview.Image = $bitmap
    $form.Controls.Add($preview)
    $list = [Windows.Forms.FlowLayoutPanel]::new()
    $list.Dock = 'Right'
    $list.Width = 370
    $list.AutoScroll = $true
    $form.Controls.Add($list)
    foreach ($item in $palette) {
        $button = [Windows.Forms.Button]::new()
        $button.Size = [Drawing.Size]::new(166, 44)
        $button.FlatStyle = 'Flat'
        $button.FlatAppearance.BorderSize = 0
        $button.BackColor = [Drawing.ColorTranslator]::FromHtml($item.Hex)
        $c = $button.BackColor
        $button.ForeColor = if (299*$c.R + 587*$c.G + 114*$c.B -gt 135000) { 'Black' } else { 'White' }
        $button.Text = '{0}    {1:N2} %' -f $item.Hex, $item.Percent
        $button.Tag = $item.Hex
        $button.Add_Click({ [Windows.Forms.Clipboard]::SetText($this.Tag) })
        $list.Controls.Add($button)
    }
    [void]$form.ShowDialog()
} finally {
    if ($form) { $form.Dispose() }
    $bitmap.Dispose()
}

