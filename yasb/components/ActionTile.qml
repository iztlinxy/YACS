import QtQuick
import QtQuick.Controls
import QtQuick.Templates as T
import "../settings"

T.Button {
    id: root
    property string glyph: ""
    property bool selected: false
    property bool danger: false
    property bool iconOnly: false
    property color glyphColor: danger ? Caelestia.error : Caelestia.primary
    implicitWidth: 148
    implicitHeight: 44
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    font.weight: Font.DemiBold
    opacity: enabled ? 1 : 0.45
    Accessible.name: text
    Accessible.role: Accessible.Button
    Accessible.selected: selected
    ToolTip.visible: iconOnly && hovered
    ToolTip.text: text
    ToolTip.delay: 500
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: Math.min(20, height / 2)
        color: root.down ? Caelestia.secondaryContainer : root.selected ? Caelestia.primaryContainer
            : root.hovered ? Caelestia.highest : Caelestia.card
        border.width: root.visualFocus || (root.selected && root.hovered) ? 2 : 0
        border.color: Caelestia.primary
        Behavior on color { ColorAnimation { duration: Desktop.feedbackMs } }
    }
    contentItem: Row {
        leftPadding: root.iconOnly ? Math.round((width - icon.implicitWidth) / 2) : 14
        spacing: 9
        MaterialIcon {
            id: icon
            visible: root.glyph !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            font.pixelSize: 20
            color: root.glyphColor
        }
        UiText {
            visible: !root.iconOnly
            width: Math.max(0, parent.width - x - 10)
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            textFormat: Text.PlainText
            font.pixelSize: 13
            font.weight: root.font.weight
            elide: Text.ElideRight
            color: root.danger ? Caelestia.error : Caelestia.text
        }
    }
}
