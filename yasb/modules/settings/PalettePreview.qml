pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../settings"

Rectangle {
    id: paletteCard
    required property string title
    required property var colors
    required property bool active

    Layout.fillWidth: true
    implicitHeight: paletteContent.implicitHeight + 24
    radius: 16
    color: colors.card
    border.color: active ? colors.accent : colors.divider

    ColumnLayout {
        id: paletteContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            UiText {
                Layout.fillWidth: true
                text: paletteCard.title
                color: paletteCard.colors.text
                font.pixelSize: 16
                font.weight: Font.DemiBold
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
            UiText {
                visible: paletteCard.active
                text: "Active"
                color: paletteCard.colors.muted
                font.pixelSize: 12
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: Math.min(4, Math.max(1, Math.floor((width + columnSpacing) / 126)))
            uniformCellWidths: true
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: [
                    { label: "Frame", sample: paletteCard.colors.frame },
                    { label: "Accent", sample: paletteCard.colors.accent },
                    { label: "Selection", sample: paletteCard.colors.selection },
                    { label: "Pressed", sample: paletteCard.colors.pressed },
                    { label: "Background", sample: paletteCard.colors.surface },
                    { label: "Cards", sample: paletteCard.colors.card },
                    { label: "Text", sample: paletteCard.colors.text },
                    { label: "Borders", sample: paletteCard.colors.divider }
                ]

                delegate: Rectangle {
                    id: swatch
                    required property var modelData
                    readonly property string hex: modelData.sample.toString().toUpperCase()
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    radius: 10
                    color: paletteCard.colors.surface
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData.label + " " + hex

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 8

                        Rectangle {
                            Layout.preferredWidth: 26
                            Layout.fillHeight: true
                            color: swatch.modelData.sample
                            radius: 6
                            border.color: Qt.alpha(paletteCard.colors.text, 0.25)
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            UiText {
                                Layout.fillWidth: true
                                text: swatch.modelData.label
                                color: paletteCard.colors.text
                                font.pixelSize: 12
                                elide: Text.ElideRight
                                Accessible.ignored: true
                            }
                            UiText {
                                Layout.fillWidth: true
                                text: swatch.hex
                                color: paletteCard.colors.muted
                                font.family: Typography.mono
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                Accessible.ignored: true
                            }
                        }
                    }
                }
            }
        }
    }
}
