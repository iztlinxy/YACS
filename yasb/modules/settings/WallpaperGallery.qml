pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import "../../components"
import "../../services"
import "../../settings"

ColumnLayout {
    id: root

    required property string currentPath
    readonly property bool dialogVisible: files.visible
    signal backRequested()
    property string errorMessage: ""
    property bool positionOnOpen: true
    property var choices: ({ items: [], index: -1, previewPath: "" })
    property string requestedWallpaper: ""

    spacing: 12
    Component.onCompleted: {
        updateChoices()
        WallpaperCatalog.refresh()
        Qt.callLater(positionAtCurrent)
    }
    onChoicesChanged: if (positionOnOpen) Qt.callLater(positionAtCurrent)
    onCurrentPathChanged: if (positionOnOpen) updateChoices()
    onVisibleChanged: if (!visible) {
        positionOnOpen = false
        if (files.visible) files.close()
    }

    Connections {
        target: WallpaperCatalog
        enabled: root.positionOnOpen
        function onImagesChanged() { root.updateChoices() }
        function onScanningChanged() {
            if (!WallpaperCatalog.scanning) Qt.callLater(root.positionAtCurrent)
        }
    }

    function updateChoices() {
        requestedWallpaper = currentPath
        choices = WallpaperCatalog.choices(currentPath)
    }

    function positionAtCurrent() {
        if (!positionOnOpen || !visible || !grid.count) return
        grid.forceLayout()
        grid.currentIndex = Math.max(0, choices.index)
        grid.positionViewAtIndex(grid.currentIndex, GridView.Center)
        grid.forceActiveFocus()
        if (!WallpaperCatalog.scanning) positionOnOpen = false
    }

    function chooseWallpaper(path: string) {
        if (!selectWallpaper(path)) return
        if (!choices.items.some(item => item.path === path)) choices = WallpaperCatalog.choices(path)
        grid.currentIndex = Math.max(0, choices.items.findIndex(item => item.path === path))
        grid.positionViewAtIndex(grid.currentIndex, GridView.Contain)
        grid.forceActiveFocus()
    }

    function selectWallpaper(path: string): bool {
        if (!path) return false
        if (path === choices.previewPath || path === requestedWallpaper) {
            errorMessage = ""
            return true
        }
        if (!WallpaperCatalog.applyWallpaper(path)) {
            errorMessage = "Could not apply the wallpaper."
            return false
        }
        requestedWallpaper = path
        errorMessage = ""
        return true
    }

    function browseCurrent() {
        if (visible && grid.activeFocus && grid.currentIndex >= 0)
            selectWallpaper(choices.items[grid.currentIndex]?.path ?? "")
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        ActionTile {
            objectName: "backFromWallpapers"
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            iconOnly: true
            text: "Back to Wallpaper & Style"
            glyph: Symbols.arrow_back
            onClicked: root.backRequested()
        }
        UiText {
            Layout.fillWidth: true
            text: "Wallpapers"
            font.pixelSize: 19
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
            id: grid
            objectName: "wallpaperGrid"
            anchors.fill: parent
            clip: true
            cellWidth: Math.floor(width / Math.max(1, Math.floor(width / 150)))
            cellHeight: 116
            model: root.visible ? root.choices.items : []
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            onCountChanged: if (root.positionOnOpen) Qt.callLater(root.positionAtCurrent)
            onMovementStarted: root.positionOnOpen = false
            Keys.onPressed: event => {
                if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down,
                     Qt.Key_Home, Qt.Key_End, Qt.Key_PageUp, Qt.Key_PageDown].includes(event.key)) {
                    root.positionOnOpen = false
                    Qt.callLater(root.browseCurrent)
                }
            }
            Keys.onReturnPressed: if (currentItem) root.chooseWallpaper((currentItem as WallpaperTile).modelData.path)
            Keys.onEnterPressed: if (currentItem) root.chooseWallpaper((currentItem as WallpaperTile).modelData.path)

            delegate: WallpaperTile {
                width: grid.cellWidth - 6
                height: grid.cellHeight - 6
                selected: grid.activeFocus ? GridView.isCurrentItem : modelData.path === root.requestedWallpaper
                onClicked: root.chooseWallpaper(modelData.path)
            }
        }

        UiText {
            anchors.centerIn: parent
            width: parent.width
            visible: grid.count === 0
            text: WallpaperCatalog.scanning ? "Looking for wallpapers…" : "No images in the library."
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 14
            color: Caelestia.muted
        }
    }

    UiText {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.errorMessage
        wrapMode: Text.WordWrap
        font.pixelSize: 13
        color: Caelestia.error
    }
    ActionTile {
        Layout.alignment: Qt.AlignRight
        Layout.preferredWidth: 155
        Layout.preferredHeight: 40
        text: "Choose file…"
        glyph: Symbols.folder_open
        onClicked: files.open()
    }
    FileDialog {
        id: files
        title: "Choose a wallpaper"
        nameFilters: ["Images (*.bmp *.jpeg *.jpg *.png *.webp)"]
        onAccepted: root.chooseWallpaper(FileStore.resolve(selectedFile.toString()))
    }

    component WallpaperTile: T.Button {
        id: tile
        required property var modelData
        property bool selected: false

        padding: 5
        hoverEnabled: true
        focusPolicy: Qt.NoFocus
        text: modelData.name
        Accessible.selected: selected

        background: Rectangle {
            radius: 12
            color: tile.hovered ? Caelestia.high : Caelestia.card
            border.color: Caelestia.primary
            border.width: tile.selected ? 2 : 0
        }
        contentItem: ColumnLayout {
            spacing: 4
            Image {
                Layout.fillWidth: true
                Layout.fillHeight: true
                source: WallpaperCatalog.imageUrl(tile.modelData.path)
                sourceSize: Qt.size(320, 180)
                fillMode: Image.PreserveAspectCrop
                clip: true
                asynchronous: true
            }
            UiText {
                Layout.fillWidth: true
                text: tile.text
                elide: Text.ElideRight
                color: Caelestia.text
            }
        }
    }
}
