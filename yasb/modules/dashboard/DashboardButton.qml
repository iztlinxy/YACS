import QtQuick
import "../../settings"
import QtQuick.Templates as T

T.Button {
    id: button
    property bool filled: false
    property string glyph: ""
    property int size: 15
    implicitWidth: 32
    implicitHeight: 32
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: text
    opacity: enabled ? 1 : 0.55
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: height / 2
        color: button.down ? Caelestia.secondaryContainer : button.hovered || button.visualFocus ? Caelestia.highest
            : button.filled ? Caelestia.high : "transparent"
    }
    contentItem: Text {
        text: button.glyph || button.text
        font.family: button.glyph ? Typography.icon : Typography.sans
        font.variableAxes: button.glyph ? Typography.iconAxes : Typography.sansAxes
        font.pixelSize: button.size
        font.weight: button.glyph ? Font.Normal : Font.DemiBold
        color: Caelestia.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
