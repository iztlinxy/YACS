pragma Singleton

import QtQuick

// SPDX-License-Identifier: GPL-3.0-only
// Adapted by YACS from caelestia-dots/shell, services/Colours.qml (M3Palette), 2026-12-15.
QtObject {
    readonly property string accent: ["rose", "peach", "sage"].includes(Desktop.overrides.accent)
        ? Desktop.overrides.accent : "wallpaper"
    readonly property bool darkTheme: Desktop.enabled("darkTheme")
    readonly property var wallpaper: Desktop.wallpaperPalette
    readonly property bool adaptive: accent === "wallpaper" && !!wallpaper
    readonly property var darkPalette: adaptive ? wallpaper.dark : ({
        frame: "#191114", surface: "#140e10", lowest: "#130c0e", low: "#22191c",
        card: darkAccent.card, control: "#31282a", hover: "#3c3235", selection: darkAccent.selection,
        pressed: "#5a3f48", accent: darkAccent.color, secondary: "#e2bdc7", text: "#efdfe2",
        muted: "#d5c2c6", ink: darkAccent.ink, outline: "#9e8c91", divider: "#514347"
    })
    readonly property var lightPalette: adaptive ? wallpaper.light : (lightPresets[accent] ?? lightPresets.rose)
    readonly property var activePalette: darkTheme ? darkPalette : lightPalette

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
    readonly property color wallpaperPrimary: (darkTheme ? wallpaper?.dark : wallpaper?.light)?.accent ?? rose
    readonly property color rose: fixedColors.rose
    readonly property color primary: activePalette.accent
    readonly property color primaryInk: activePalette.ink
    readonly property color primaryContainer: activePalette.selection
    readonly property color secondary: activePalette.secondary
    readonly property color secondaryContainer: activePalette.pressed
    readonly property color tertiary: fixedColors.tertiary
    readonly property color tertiaryInk: fixedColors.tertiaryInk
    readonly property color success: fixedColors.success
    readonly property color error: fixedColors.error
    readonly property color scrim: "#000000"

    readonly property var darkColors: ({
        rose: "#ffb0ca", tertiary: "#f0bc95", tertiaryInk: "#48290c", success: "#b5ccba", error: "#ffb4ab"
    })
    readonly property var lightColors: ({
        rose: "#7f2749", tertiary: "#79350e", tertiaryInk: "#ffffff", success: "#26573f", error: "#8a211f"
    })
    readonly property var fixedColors: darkTheme ? darkColors : lightColors

    readonly property var darkAccent: accent === "peach"
        ? { color: darkColors.tertiary, selection: "#623f21", ink: darkColors.tertiaryInk, card: "#52341b" }
        : accent === "sage" ? { color: darkColors.success, selection: "#374b3e", ink: "#213528", card: "#2e3e34" }
        : { color: darkColors.rose, selection: "#6f334a", ink: "#541d34", card: "#5c2a3e" }
    readonly property var lightPresets: ({
        rose: {
            frame: "#f9d4dd", surface: "#fef7f9", lowest: "#fffdfd", low: "#f9eef1",
            card: "#f6e6ea", control: "#f3dbe1", hover: "#f3ced8", selection: "#f9bdce",
            pressed: "#ecb3c3", accent: lightColors.rose, secondary: "#7a4254", text: "#24191c",
            muted: "#59464b", ink: "#fefbfc", outline: "#685359", divider: "#a99197"
        },
        peach: {
            frame: "#f9d7c8", surface: "#fef8f5", lowest: "#fffdfc", low: "#f9efeb",
            card: "#f6e7e0", control: "#f3ddd3", hover: "#f3d1c2", selection: "#f9c2a9",
            pressed: "#ecb8a0", accent: lightColors.tertiary, secondary: "#754934", text: "#241a15",
            muted: "#594840", ink: "#fefbfa", outline: "#67554c", divider: "#a99389"
        },
        sage: {
            frame: "#cce7d7", surface: "#f5fbf7", lowest: "#fbfefd", low: "#ebf3ef",
            card: "#e1eee7", control: "#d5e7dd", hover: "#c6e1d1", selection: "#b6dac5",
            pressed: "#accfbb", accent: lightColors.success, secondary: "#415d4e", text: "#161f1a",
            muted: "#425048", ink: "#fafcfb", outline: "#4f5e55", divider: "#8c9d93"
        }
    })
}
