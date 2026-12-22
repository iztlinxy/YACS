pragma Singleton

import QtQuick

// Register the bundled defaults in YASB without installing them in Windows.
QtObject {
    readonly property FontLoader google: FontLoader { source: "../fonts/GoogleSansFlex/GoogleSansFlex.ttf" }
    readonly property FontLoader rubik: FontLoader { source: "../fonts/Rubik.ttf" }
    readonly property FontLoader caskaydia: FontLoader { source: "../fonts/CaskaydiaCoveNerdFont-Regular.ttf" }
    readonly property FontLoader material: FontLoader { source: "../fonts/MaterialSymbolsRounded.ttf" }

    readonly property var systemFamilies: Qt.fontFamilies()
    readonly property var textFamilies: Array.from(new Set([google.name, rubik.name, caskaydia.name, ...systemFamilies]))
        .filter(family => family && !family.startsWith("@") && !family.startsWith("Material Symbols "))
        .sort((left, right) => left.localeCompare(right))
    // These families share the private-use codepoints in Symbols.qml.
    readonly property var iconFamilies: ["Material Symbols Outlined", "Material Symbols Rounded", "Material Symbols Sharp"]
        .filter(family => family === material.name || systemFamilies.includes(family))

    readonly property string sans: selectedFamily("fontInterface", textFamilies) || google.name || "Segoe UI"
    readonly property string clock: selectedFamily("fontClock", textFamilies) || rubik.name || sans
    readonly property string mono: selectedFamily("fontMetrics", textFamilies) || caskaydia.name || sans
    readonly property string icon: selectedFamily("fontIcons", iconFamilies) || material.name
    readonly property var sansAxes: sans === google.name ? ({ ROND: 25 }) : ({})
    readonly property var iconAxes: ({ FILL: 0, GRAD: 0, opsz: 24, wght: 400 })

    function selectedFamily(key: string, families: var): string {
        const requested = Desktop.overrides[key]
        return families.includes(requested) ? requested : ""
    }

    function setFamily(key: string, family: string) {
        const next = Object.assign({}, Desktop.overrides)
        if (family) next[key] = family
        else delete next[key]
        Desktop.save(next)
    }
}
