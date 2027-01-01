pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

SettingsSurface {
    id: root
    signal revealRequested(Item item)
    property ComboBox openFontPicker: null
    readonly property bool dialogVisible: !!openFontPicker?.popup.visible
    readonly property real popupLimit: Math.max(80, Window.height - 40)

    implicitHeight: fontCard.implicitHeight

    Column {
        id: fontCard
        width: parent.width
        bottomPadding: fontHeader.checked ? 12 : 0

        SettingsButton {
            id: fontHeader
            objectName: "fontToggle"
            width: fontCard.width
            height: 46
            text: "Fonts"
            glyph: Symbols.font_download
            trailingGlyph: checked ? Symbols.expand_less : Symbols.expand_more
            checkable: true
            Accessible.expanded: checked
            onActiveFocusChanged: if (activeFocus) root.revealRequested(fontHeader)
            onClicked: if (checked) Qt.callLater(root.revealRequested, fontRepeater.itemAt(0))
        }

        ColumnLayout {
            width: fontCard.width - 24
            anchors.horizontalCenter: parent.horizontalCenter
            visible: fontHeader.checked
            spacing: 10

            Repeater {
                id: fontRepeater
                model: [
                    { usage: "Interface", role: "sans", key: "fontInterface", loader: Typography.google },
                    { usage: "Clocks", role: "clock", key: "fontClock", loader: Typography.rubik },
                    { usage: "Performance and network metrics", role: "mono", key: "fontMetrics", loader: Typography.caskaydia },
                    { usage: "Icons", role: "icon", key: "fontIcons", loader: Typography.material }
                ]

                delegate: ColumnLayout {
                    id: fontRow
                    required property var modelData
                    readonly property string family: Typography[modelData.role]
                    readonly property var families: modelData.role === "icon" ? Typography.iconFamilies : Typography.textFamilies
                    readonly property string preference: Typography.selectedFamily(modelData.key, families)
                    readonly property int loadStatus: modelData.loader.status
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        UiText {
                            Layout.fillWidth: true
                            text: fontRow.modelData.usage
                            color: Caelestia.text
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                        }
                        UiText {
                            text: {
                                if (fontRow.preference) return "Active"
                                if (fontRow.loadStatus === FontLoader.Loading) return "Loadingâ€¦"
                                if (!fontRow.family) return "Unavailable"
                                return fontRow.loadStatus === FontLoader.Ready && !Desktop.overrides[fontRow.modelData.key]
                                    ? "Loaded" : "Fallback"
                            }
                            color: Caelestia.muted
                            font.pixelSize: 12
                        }
                    }

                    ComboBox {
                        id: picker
                        objectName: fontRow.modelData.key
                        Layout.fillWidth: true
                        implicitHeight: 36
                        leftPadding: 12
                        font.family: Typography.google.name || "Segoe UI"
                        font.pixelSize: 13
                        focusPolicy: Qt.StrongFocus
                        Accessible.name: fontRow.modelData.usage
                        model: fontRow.families
                        currentIndex: fontRow.families.indexOf(fontRow.family)
                        displayText: fontRow.family || "No active font"
                        onActivated: index => Typography.setFamily(fontRow.modelData.key, fontRow.families[index])
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(fontRow)

                        contentItem: UiText {
                            text: picker.displayText
                            font.pixelSize: 14
                            color: Caelestia.text
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }
                        indicator: MaterialIcon {
                            x: picker.width - width - 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: picker.popup.visible ? Symbols.expand_less : Symbols.expand_more
                            font.pixelSize: 18
                            color: Caelestia.muted
                        }
                        rightPadding: 36
                        delegate: ItemDelegate {
                            id: option
                            required property int index
                            required property string modelData
                            width: picker.width - 12
                            height: 42
                            leftPadding: 12
                            rightPadding: 12
                            highlighted: picker.highlightedIndex === index
                            contentItem: RowLayout {
                                spacing: 8
                                UiText {
                                    Layout.fillWidth: true
                                    text: option.modelData
                                    font.family: fontRow.modelData.role === "icon" ? Typography.sans : option.modelData
                                    font.pixelSize: 15
                                    color: Caelestia.text
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                }
                                MaterialIcon {
                                    visible: picker.currentIndex === option.index
                                    text: Symbols.check
                                    font.pixelSize: 18
                                    color: Caelestia.primary
                                }
                            }
                            background: Rectangle {
                                radius: 9
                                color: picker.currentIndex === option.index ? Caelestia.primaryContainer
                                    : option.highlighted || option.hovered ? Caelestia.highest : "transparent"
                            }
                        }
                        popup: Popup {
                            y: picker.height + 4
                            width: picker.width
                            height: Math.min(252, choices.contentHeight + 12, root.popupLimit)
                            padding: 6
                            topMargin: 6
                            bottomMargin: 6
                            background: Rectangle {
                                radius: 15
                                color: Caelestia.high
                                border.color: Caelestia.divider
                            }
                            contentItem: ListView {
                                id: choices
                                clip: true
                                model: picker.delegateModel
                                currentIndex: picker.highlightedIndex
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                            }
                        }

                        palette.buttonText: Caelestia.text
                        palette.text: Caelestia.text
                        palette.dark: Caelestia.muted
                        palette.window: Caelestia.high
                        palette.mid: Caelestia.divider
                        palette.highlight: Caelestia.primaryContainer
                        palette.highlightedText: Caelestia.text

                        background: Rectangle {
                            radius: 10
                            color: picker.down || picker.hovered ? Caelestia.highest : Caelestia.high
                            border.width: picker.visualFocus ? 2 : 1
                            border.color: picker.visualFocus ? Caelestia.primary : Caelestia.divider
                        }

                        Connections {
                            target: picker.popup
                            function onVisibleChanged() {
                                if (picker.popup.visible) root.openFontPicker = picker
                                else if (root.openFontPicker === picker) root.openFontPicker = null
                            }
                        }
                    }
                }
            }
        }
    }
}
