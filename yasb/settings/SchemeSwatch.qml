import QtQuick

Rectangle {
    id: root
    required property var entry
    readonly property var tones: entry ? Caelestia.paletteFor(entry.id, Caelestia.darkTheme) : Caelestia.activePalette
    radius: width / 2
    color: tones.surface
    border.color: tones.outline
    Item {
        anchors.right: parent.right
        width: parent.width / 2
        height: parent.height
        clip: true
        Rectangle {
            anchors.right: parent.right
            width: root.width
            height: root.height
            radius: width / 2
            color: root.tones.accent
        }
    }
}
