import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../settings"

T.Button {
    id: button
    required property string glyph
    property string trailingGlyph: ""
    property bool accentDescription: false
    property string description: ""
    property bool circularIcon: false

    height: 58
    leftPadding: 14
    rightPadding: 18
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.description: description
    background: Rectangle {
        radius: 16
        color: button.hovered ? Caelestia.high : "transparent"
        border.width: button.visualFocus ? 2 : 0
        border.color: Caelestia.primary
    }
    contentItem: RowLayout {
        spacing: 10
        Rectangle {
            Layout.preferredWidth: button.circularIcon ? 36 : 22
            Layout.preferredHeight: 36
            radius: 18
            color: !button.circularIcon ? "transparent" : button.checked ? Caelestia.primary : Caelestia.highest
            MaterialIcon {
                anchors.centerIn: parent
                text: button.glyph
                font.pixelSize: 20
                color: button.circularIcon && button.checked ? Caelestia.primaryInk : Caelestia.muted
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            UiText {
                Layout.fillWidth: true
                text: button.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.pixelSize: 14
                color: Caelestia.text
            }
            UiText {
                Layout.fillWidth: true
                visible: text !== ""
                text: button.description
                elide: Text.ElideRight
                font.pixelSize: 12
                color: button.accentDescription ? Caelestia.primary : Caelestia.muted
            }
        }
        MaterialIcon {
            visible: text !== ""
            text: button.trailingGlyph
            font.pixelSize: 18
            color: button.checked ? Caelestia.primary : Caelestia.muted
        }
    }
}
