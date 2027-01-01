pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

ComboBox {
    id: control
    Layout.fillWidth: false
    Layout.minimumWidth: 0
    Layout.preferredHeight: 30
    textRole: "label"
    valueRole: "value"
    font.family: Typography.sans
    font.pixelSize: 12
    palette.text: Caelestia.text
    palette.buttonText: Caelestia.text
    palette.base: Caelestia.high
    palette.window: Caelestia.high
    palette.highlight: Caelestia.primaryContainer
    palette.highlightedText: Caelestia.text
    contentItem: UiText {
        text: control.displayText
        color: Caelestia.text
        font.pixelSize: 12
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    leftPadding: 10
    rightPadding: 28
    indicator: MaterialIcon {
        x: control.width - width - 8
        anchors.verticalCenter: parent.verticalCenter
        text: control.popup.visible ? Symbols.expand_less : Symbols.expand_more
        font.pixelSize: 18
        color: Caelestia.muted
    }
    background: Rectangle {
        radius: 10
        color: Caelestia.high
        border.width: control.visualFocus ? 2 : 0
        border.color: Caelestia.primary
    }
}
