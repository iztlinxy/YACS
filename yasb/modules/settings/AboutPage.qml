pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../settings"

ColumnLayout {
    id: root
    required property string version
    signal revealRequested(Item item)
    property string launchError: ""
    spacing: 12

    function openLink(url: string) {
        launchError = Qt.openUrlExternally(url) ? "" : "Could not open the link in your browser."
    }

    AboutCard {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Rectangle {
                Layout.preferredWidth: 52
                Layout.preferredHeight: 52
                radius: 18
                color: Caelestia.primaryContainer
                MaterialIcon {
                    anchors.centerIn: parent
                    text: Symbols.desktop_windows
                    font.pixelSize: 26
                    color: Caelestia.primary
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                UiText {
                    text: "YACS"
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
                AboutText {
                    Layout.fillWidth: true
                    text: "Yet Another Caelestia Style"
                }
            }
        }
        AboutText {
            Layout.fillWidth: true
            text: "A Caelestia-inspired desktop for Windows, built with YASB and GlazeWM."
        }
    }

    AboutCard {
        Layout.fillWidth: true
        UiText {
            text: "System information"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
        Repeater {
            model: [
                { label: "YACS version", value: root.version || "Unavailable" },
                { label: "Platform", value: Qt.platform.os === "windows" ? "Windows" : Qt.platform.os }
            ]
            delegate: RowLayout {
                id: infoRow
                required property var modelData
                Layout.fillWidth: true
                AboutText {
                    Layout.fillWidth: true
                    text: infoRow.modelData.label
                }
                UiText {
                    text: infoRow.modelData.value
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
            }
        }
    }

    AboutCard {
        Layout.fillWidth: true
        UiText {
            text: "Project and credits"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
        AboutText {
            Layout.fillWidth: true
            text: "Inspired by Caelestia Shell. YASB supplies the desktop panels and GlazeWM manages window tiling."
        }
        Repeater {
            model: [
                { label: "YACS repository", url: "https://github.com/iztlinxy/YACS" },
                { label: "Release notes", url: "https://github.com/iztlinxy/YACS/releases" },
                { label: "Caelestia Shell", url: "https://github.com/caelestia-dots/shell" },
                { label: "YASB", url: "https://github.com/amnweb/yasb" },
                { label: "GlazeWM", url: "https://github.com/glzr-io/glazewm" }
            ]
            delegate: ActionTile {
                id: link
                required property var modelData
                Layout.fillWidth: true
                text: modelData.label
                glyph: Symbols.open_in_new
                onClicked: root.openLink(modelData.url)
                onActiveFocusChanged: if (activeFocus) root.revealRequested(link)
            }
        }
        AboutText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.launchError
            color: Caelestia.error
        }
    }

    component AboutCard: Rectangle {
        default property alias contents: body.data
        implicitHeight: body.implicitHeight + 28
        radius: 18
        color: Caelestia.card
        ColumnLayout {
            id: body
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10
        }
    }
    component AboutText: UiText {
        font.pixelSize: 14
        wrapMode: Text.WordWrap
        color: Caelestia.muted
    }
}
