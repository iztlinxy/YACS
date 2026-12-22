pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"

Rectangle {
    id: root
    required property date now
    readonly property bool clock24: Desktop.enabled("clock24")
    width: 101; height: 278; radius: 16
    color: Caelestia.card
    Column {
        anchors.centerIn: parent
        UiText {
            font.family: Typography.clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: String(root.clock24 ? root.now.getHours() : root.now.getHours() % 12 || 12).padStart(2, "0")
            font.pixelSize: 34; font.weight: Font.Bold
            color: Caelestia.primary
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 5
            Repeater {
                model: 3
                Rectangle { width: 6; height: 6; radius: 3; color: Caelestia.text }
            }
        }
        UiText {
            font.family: Typography.clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "mm")
            font.pixelSize: 34; font.weight: Font.Bold
            color: Caelestia.primary
        }
        UiText {
            font.family: Typography.clock
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !root.clock24
            text: root.now.getHours() < 12 ? "AM" : "PM"
            font.pixelSize: 21; font.weight: Font.Bold
            color: Caelestia.text
        }
    }
}
