pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Templates as T
import "../../settings"

T.Button {
    id: tile
    required property int index
    required property var modelData
    required property var monitor
    // MultiEffect masks are unavailable with the software renderer.
    readonly property real cornerRadius: GraphicsInfo.api === GraphicsInfo.Software ? 0 : 14
    readonly property bool selected: GridView.isCurrentItem
    readonly property bool showActions: hover.hovered || (selected && GridView.view.activeFocus)
        || download.activeFocus || apply.activeFocus || external.activeFocus
    signal requested(bool edit, bool applyWallpaper)

    padding: 0
    focusPolicy: Qt.NoFocus
    Accessible.name: "Wallhaven " + modelData.id + ", " + modelData.resolution
    Accessible.selected: selected
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    onClicked: requested(false, false)
    onPressAndHold: { GridView.view.currentIndex = index; GridView.view.forceActiveFocus() }
    background: Rectangle {
        radius: tile.cornerRadius
        color: Caelestia.low
    }
    contentItem: Item {
        Item {
            anchors.fill: parent
            clip: true
            layer.enabled: tile.cornerRadius > 0
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: mask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
            Rectangle {
                id: mask
                anchors.fill: parent
                radius: tile.cornerRadius
                visible: false
                layer.enabled: parent.layer.enabled
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: photo.status !== Image.Ready
                text: Symbols.wallpaper
                font.pixelSize: 30
                color: Caelestia.outline
            }
            Image {
                id: photo
                anchors.fill: parent
                source: tile.monitor.thumbnails[tile.modelData.id] ?? ""
                sourceSize: Qt.size(640, 360)
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                opacity: status === Image.Ready ? 1 : 0
                scale: tile.showActions ? 1.04 : 1
                Behavior on opacity { NumberAnimation { duration: Desktop.selectionMs } }
                Behavior on scale { NumberAnimation { duration: Desktop.selectionMs; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.52; color: "transparent" }
                    GradientStop { position: 1; color: Qt.alpha(Caelestia.scrim, 0.78) }
                }
            }
        }
        UiText {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 12
            text: photo.status === Image.Error || (tile.modelData.id in tile.monitor.thumbnails && !photo.source.toString())
                ? "Preview unavailable" : tile.modelData.resolution.replace("x", " × ")
            color: Caelestia.darkPalette.text
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
        Row {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8
            spacing: 4
            opacity: tile.showActions ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: Desktop.feedbackMs } }
            SettingsAction {
                id: external
                width: 32; height: 32
                iconOnly: true
                text: "View on Wallhaven"
                glyph: Symbols.open_in_new
                onClicked: Qt.openUrlExternally("https://wallhaven.cc/w/" + tile.modelData.id)
            }
            SettingsAction {
                id: download
                objectName: "wallhavenDownload"
                width: 32; height: 32
                iconOnly: true
                text: "Download"
                glyph: Symbols.arrow_downward
                enabled: !tile.monitor.downloading
                onClicked: tile.requested(true, false)
            }
            SettingsAction {
                id: apply
                objectName: "wallhavenApply"
                width: 32; height: 32
                iconOnly: true
                selected: true
                text: "Download and apply"
                glyph: Symbols.wallpaper
                enabled: !tile.monitor.downloading
                onClicked: tile.requested(true, true)
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: tile.cornerRadius
            color: "transparent"
            border.width: tile.showActions ? 2 : 0
            border.color: Caelestia.primary
        }
    }
}
