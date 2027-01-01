# Licenses and credits



The original YACS code and documentation are available under the [MIT License](../../LICENSE).
Anyone may use, modify and redistribute that work, including commercially,
provided the copyright and permission notices accompany copies or substantial portions.

The following files carry separate [GNU GPL version 3](GPL-3.0.txt) notices. They ship
in editable source form with the desktop.

- [glazewm/config.yaml](../../glazewm/config.yaml) adapts the [GlazeWM sample](https://github.com/glzr-io/glazewm/blob/v3.10.1/resources/assets/sample-config.yaml) by the [GlazeWM project](https://github.com/glzr-io/glazewm/blob/v3.10.1/LICENSE.md). YACS changed startup, window rules, borders and shortcuts.
- [Read-WallpaperPalette.cs](../../yasb/services/wallpapers/Read-WallpaperPalette.cs) and [Caelestia.qml](../../yasb/settings/Caelestia.qml) adapt the M3Palette colors from [Caelestia Shell](https://github.com/caelestia-dots/shell/blob/main/services/Colours.qml). YACS derives the desktop palette from the wallpaper. See the [upstream license](https://github.com/caelestia-dots/shell/blob/main/LICENSE).
- [Caelestia.qml](../../yasb/settings/Caelestia.qml) contains the YACS role subset of [Caelestia's default palettes](https://github.com/caelestia-dots/lib/tree/e9b9fa652141e23f661cf44e0a8f60c3a0ac615e/src/scheme/data/caelestia/default). The wallpaper analyser adapts the brightness detection from the same revision. See the [Caelestia lib license](https://github.com/caelestia-dots/lib/blob/e9b9fa652141e23f661cf44e0a8f60c3a0ac615e/LICENSE).

[YASB](https://github.com/amnweb/yasb/blob/main/LICENSE) and [GlazeWM](https://github.com/glzr-io/glazewm/blob/main/LICENSE.md)
are installed separately under their own licenses. Download them from their publishers.

YACS modified Material Symbols Rounded by subsetting it to the icon catalog in
`yasb/settings/Symbols.qml`. The other three fonts are unmodified. Original licenses and notices
are included in [Bundled fonts](#bundled-fonts).

The wallpaper renderer bundles the small [U²-Net model](https://github.com/xuebinqin/U-2-Net)
by Xuebin Qin, Zichen Zhang, Chenyang Huang, Masood Dehghan, Osmar R. Zaiane, and Martin Jagersand.

## Bundled fonts

| Source | License and notices |
| --- | --- |
| [Google Sans Flex](https://github.com/google/fonts/tree/main/ofl/googlesansflex) | [SIL OFL 1.1](../../yasb/fonts/GoogleSansFlex/OFL.txt) · [Trademarks](../../yasb/fonts/GoogleSansFlex/TRADEMARKS.md) |
| [Rubik](https://github.com/google/fonts/tree/main/ofl/rubik) | [SIL OFL 1.1](../../yasb/fonts/Rubik-OFL.txt) |
| [CaskaydiaCove Nerd Font](https://github.com/ryanoasis/nerd-fonts/tree/master/patched-fonts/CascadiaCode) | [SIL OFL 1.1](../../yasb/fonts/CaskaydiaCove-OFL.txt) · [Nerd Fonts](../../yasb/fonts/NerdFonts-LICENSE.txt) |
| [Material Symbols Rounded](https://github.com/google/material-design-icons/tree/master/variablefont) | [Apache 2.0](../../yasb/fonts/MaterialSymbolsRounded-LICENSE.txt) |


