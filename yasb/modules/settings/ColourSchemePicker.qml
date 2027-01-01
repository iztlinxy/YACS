pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

Column {
    id: root
    signal revealRequested(Item item)
    spacing: 10
    topPadding: 12
    bottomPadding: 12

    UiText {
        x: 14
        text: "Colour scheme"
        color: Caelestia.text
        font.pixelSize: 14
        font.weight: Font.DemiBold
    }
    GridLayout {
        width: parent.width - 24
        anchors.horizontalCenter: parent.horizontalCenter
        columns: width >= 414 ? 3 : width >= 268 ? 2 : 1
        uniformCellWidths: true
        columnSpacing: 8
        rowSpacing: 8
        Repeater {
            objectName: "schemeChoices"
            model: Caelestia.styles
            delegate: Button {
                id: choice
                required property var modelData
                readonly property var tones: Caelestia.paletteFor(modelData.id, Caelestia.darkTheme)
                objectName: "scheme_" + modelData.id
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 92
                padding: 6
                text: modelData.label
                checked: Caelestia.scheme === modelData.id
                focusPolicy: Qt.StrongFocus
                hoverEnabled: true
                Accessible.role: Accessible.RadioButton
                Accessible.checked: checked
                Accessible.description: modelData.description
                ToolTip.visible: hovered
                ToolTip.delay: 550
                ToolTip.text: modelData.description
                onClicked: Caelestia.selectScheme(modelData.id)
                onActiveFocusChanged: if (activeFocus) root.revealRequested(choice)
                background: Rectangle {
                    radius: 16
                    color: choice.hovered ? Caelestia.highest : Caelestia.surface
                    border.width: choice.visualFocus || choice.checked ? 2 : 1
                    border.color: choice.visualFocus || choice.checked ? Caelestia.primary : Caelestia.divider
                }
                contentItem: ColumnLayout {
                    spacing: 4
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 11
                        color: choice.tones.frame
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 5
                            anchors.leftMargin: 13
                            radius: 7
                            color: choice.tones.card
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                spacing: 5
                                UiText {
                                    Layout.fillWidth: true
                                    text: "Aa"
                                    font.pixelSize: 16
                                    color: choice.tones.text
                                }
                                Rectangle { implicitWidth: 14; implicitHeight: 14; radius: 7; color: choice.tones.secondary }
                                Rectangle { implicitWidth: 22; implicitHeight: 22; radius: 11; color: choice.tones.accent }
                            }
                        }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4
                        MaterialIcon {
                            visible: choice.checked
                            text: Symbols.check
                            color: Caelestia.primary
                            font.pixelSize: 15
                        }
                        UiText {
                            text: choice.text
                            color: choice.checked ? Caelestia.primary : Caelestia.text
                            font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }
}
