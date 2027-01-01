pragma Singleton

import QtQuick
import "ColourSchemes.js" as Schemes

// SPDX-License-Identifier: GPL-3.0-only
// Adapted by YACS from caelestia-dots/shell, services/Colours.qml (M3Palette), 2026-12-15.
QtObject {
    readonly property bool darkTheme: automaticMode && wallpaper?.analysis ? wallpaper.analysis.dark : Desktop.enabled("darkTheme")
    readonly property var wallpaper: Desktop.wallpaperPalette
    readonly property bool adaptive: !!wallpaper
    readonly property var baseDark: adaptive ? wallpaper.dark : ({
        frame: "#191114", surface: "#140e10", lowest: "#130c0e", low: "#22191c",
        card: "#5c2a3e", control: "#31282a", hover: "#3c3235", selection: "#6f334a",
        pressed: "#5a3f48", accent: darkColors.rose, secondary: "#e2bdc7", text: "#efdfe2",
        muted: "#d5c2c6", ink: "#541d34", outline: "#9e8c91", divider: "#514347"
    })
    readonly property var baseLight: adaptive ? wallpaper.light : ({
        frame: "#f9d4dd", surface: "#fef7f9", lowest: "#fffdfd", low: "#f9eef1",
        card: "#f6e6ea", control: "#f3dbe1", hover: "#f3ced8", selection: "#f9bdce",
        pressed: "#ecb3c3", accent: lightColors.rose, secondary: "#7a4254", text: "#24191c",
        muted: "#59464b", ink: "#fefbfc", outline: "#685359", divider: "#a99197"
    })
    readonly property var schemes: wallpaper?.schemes ?? Schemes.build(baseDark, baseLight)
    readonly property var styles: Schemes.styles
    readonly property string scheme: Schemes.resolve(Desktop.overrides.schemeId ?? Desktop.overrides.colourScheme)
    readonly property bool automaticMode: Desktop.overrides.smartMode ?? (Desktop.overrides.schemeId === "dynamic/auto")
    readonly property var darkPalette: paletteFor(scheme, true)
    readonly property var lightPalette: paletteFor(scheme, false)
    readonly property var activePalette: darkTheme ? darkPalette : lightPalette

    function paletteFor(id: string, dark: bool): var {
        const pair = schemes[Schemes.resolve(id)]
        return dark ? pair.dark : pair.light
    }

    function findSchemes(query: string): var {
        return styles.filter(style => style.id.includes(query.trim().toLowerCase()))
    }
    function selectScheme(id: string) {
        if (!styles.some(style => style.id === id)) return
        const next = Object.assign({}, Desktop.overrides, { schemeId: id, smartMode: automaticMode })
        delete next.colourScheme
        Desktop.save(next)
    }
    function toggleMode() {
        Desktop.save(Object.assign({}, Desktop.overrides, { darkTheme: !darkTheme, smartMode: false }))
    }

    readonly property color frame: activePalette.frame
    readonly property color surface: activePalette.surface
    readonly property color lowest: activePalette.lowest
    readonly property color low: activePalette.low
    readonly property color card: activePalette.card
    readonly property color high: activePalette.control
    readonly property color highest: activePalette.hover
    readonly property color text: activePalette.text
    readonly property color muted: activePalette.muted
    readonly property color outline: activePalette.outline
    readonly property color divider: activePalette.divider
    readonly property color rose: fixedColors.rose
    readonly property color primary: activePalette.accent
    readonly property color primaryInk: activePalette.ink
    readonly property color primaryContainer: activePalette.selection
    readonly property color secondary: activePalette.secondary
    readonly property color secondaryContainer: activePalette.pressed
    readonly property color tertiary: activePalette.tertiary ?? fixedColors.tertiary
    readonly property color tertiaryInk: activePalette.tertiaryInk ?? fixedColors.tertiaryInk
    readonly property color success: fixedColors.success
    readonly property color error: activePalette.error ?? fixedColors.error
    readonly property color scrim: "#000000"

    readonly property var darkColors: ({
        rose: "#ffb0ca", tertiary: "#f0bc95", tertiaryInk: "#48290c", success: "#b5ccba", error: "#ffb4ab"
    })
    readonly property var lightColors: ({
        rose: "#7f2749", tertiary: "#79350e", tertiaryInk: "#ffffff", success: "#26573f", error: "#8a211f"
    })
    readonly property var fixedColors: darkTheme ? darkColors : lightColors

}
