import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../settings"

T.Button {
    id: row
    property bool selected: false
    property bool grouped: false
    property string description: ""

    implicitHeight: Math.max(46, label.implicitHeight + 16)
    leftPadding: 12
    rightPadding: 12
    topPadding: 8
    bottomPadding: 8
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.role: Accessible.CheckBox
    Accessible.checked: selected
    Accessible.description: description

    background: Rectangle {
        radius: 14
        color: row.hovered ? Caelestia.high : row.grouped ? "transparent" : Caelestia.card
        border.width: row.visualFocus ? 2 : 0
        border.color: Caelestia.primary
    }

    contentItem: RowLayout {
        spacing: 8

        ColumnLayout {
            id: label
            Layout.fillWidth: true
            spacing: 1
            UiText {
                Layout.fillWidth: true
                text: row.text
                color: Caelestia.text
                font.pixelSize: 14
                wrapMode: Text.WordWrap
            }
            UiText {
                Layout.fillWidth: true
                visible: text !== ""
                text: row.description
                color: Caelestia.muted
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
        Rectangle {
            id: track
            opacity: row.enabled ? 1 : 0.5
            Layout.preferredWidth: 42
            Layout.preferredHeight: 24
            radius: height / 2
            color: row.selected ? Caelestia.primary : Caelestia.high
            border.color: row.selected ? Caelestia.primary : Caelestia.outline
            border.width: 1

            Rectangle {
                x: row.selected ? track.width - width - 3 : 3
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: width
                radius: width / 2
                color: row.selected ? Caelestia.primaryInk : Caelestia.outline

                MaterialIcon {
                    anchors.centerIn: parent
                    text: row.selected ? Symbols.check : Symbols.close
                    font.pixelSize: 13
                    color: row.selected ? Caelestia.primary : Caelestia.surface
                }
            }
        }
    }
}
