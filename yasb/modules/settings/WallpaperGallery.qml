pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import "../../components"
import "../../services"
import "../../settings"

ColumnLayout {
    id: root
    property var monitor: Wallhaven
    readonly property bool dialogVisible: resolution.popup.visible || category.popup.visible || sorting.popup.visible
    readonly property var selection: monitor.results[grid.currentIndex] ?? null
    readonly property bool compact: width < 560
    property string localError: ""
    signal backRequested()
    spacing: 8

    Component.onCompleted: {
        searchField.forceActiveFocus()
        if (!monitor.searched && !monitor.searching && !monitor.error) startSearch()
    }
    function startSearch(page = 1) {
        localError = ""
        monitor.search(searchField.text, resolution.currentValue ?? "", category.currentValue ?? "111",
            sorting.currentValue ?? "date_added", page)
    }
    function downloadSelection(apply: bool) {
        if (selection) monitor.download(selection, apply)
    }
    function openFolder() {
        localError = Qt.openUrlExternally(WallpaperCatalog.imageUrl(monitor.downloadFolder))
            ? "" : "Could not open the download folder."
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
            text: "Wallhaven"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
        UiText {
            visible: root.monitor.searched
            text: root.monitor.total + " wallpapers"
            font.pixelSize: 12
            color: Caelestia.muted
        }
        ActionTile {
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            iconOnly: true
            text: "Open downloaded wallpapers"
            glyph: Symbols.folder_open
            enabled: !!root.monitor.savedPath || FileStore.exists(root.monitor.downloadFolder)
            onClicked: root.openFolder()
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        TextField {
            id: searchField
            objectName: "wallhavenQuery"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 32
            text: root.monitor.query
            placeholderText: "Search wallpapers…"
            Accessible.name: "Search Wallhaven"
            font.family: Typography.sans
            font.pixelSize: 13
            color: Caelestia.text
            placeholderTextColor: Caelestia.muted
            selectionColor: Caelestia.primaryContainer
            selectedTextColor: Caelestia.text
            selectByMouse: true
            leftPadding: 12
            rightPadding: 12
            onAccepted: root.startSearch()
            background: Rectangle {
                radius: 10
                color: Caelestia.high
                border.width: searchField.activeFocus ? 2 : 1
                border.color: searchField.activeFocus ? Caelestia.primary : Caelestia.divider
            }
        }
        ActionTile {
            objectName: "wallhavenSearch"
            Layout.preferredWidth: root.compact ? 36 : 96
            Layout.preferredHeight: 32
            text: "Search"
            iconOnly: root.compact
            glyph: Symbols.search
            enabled: !root.monitor.searching && root.monitor.ready
            selected: true
            onClicked: root.startSearch()
        }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        columnSpacing: 8
        rowSpacing: 6
        Filter {
            id: resolution
            objectName: "wallhavenResolution"
            Accessible.name: "Minimum resolution"
            model: [ { label: "Any resolution", value: "" }, { label: "1080p or larger", value: "1920x1080" },
                { label: "1440p or larger", value: "2560x1440" }, { label: "4K or larger", value: "3840x2160" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.resolution))
        }
        Filter {
            id: category
            Accessible.name: "Category"
            model: [ { label: "All categories", value: "111" }, { label: "General", value: "100" },
                { label: "Anime", value: "010" }, { label: "People", value: "001" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.categories))
        }
        Filter {
            id: sorting
            Accessible.name: "Sort wallpapers"
            model: [ { label: "Latest", value: "date_added" }, { label: "Relevance", value: "relevance" },
                { label: "Popular", value: "toplist" }, { label: "Random", value: "random" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.sorting))
        }
    }
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 80
        GridView {
            id: grid
            objectName: "wallhavenResults"
            anchors.fill: parent
            clip: true
            model: root.monitor.results
            cellWidth: width / Math.max(1, Math.floor(width / 240))
            cellHeight: Math.round((cellWidth - 6) * 9 / 16) + 6
            currentIndex: -1
            onCountChanged: { currentIndex = count ? 0 : -1; positionViewAtBeginning() }
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: T.Button {
                id: tile
                required property int index
                required property var modelData
                readonly property bool selected: GridView.isCurrentItem
                width: grid.cellWidth - 6
                height: grid.cellHeight - 6
                padding: 0
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                Accessible.name: "Wallhaven " + modelData.id + ", " + modelData.resolution
                Accessible.selected: selected
                ToolTip.visible: hovered
                ToolTip.text: modelData.resolution + " · " + (modelData.size / 1048576).toFixed(1) + " MB · #" + modelData.id
                ToolTip.delay: 500
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                onClicked: { grid.currentIndex = index; grid.forceActiveFocus() }
                background: Rectangle {
                    color: Caelestia.low
                }
                contentItem: Item {
                    Image {
                        id: thumbnail
                        anchors.fill: parent
                        source: root.monitor.thumbnails[tile.modelData.id] ?? ""
                        sourceSize: Qt.size(640, 360)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    UiText {
                        anchors.centerIn: parent
                        visible: thumbnail.status !== Image.Ready
                        text: thumbnail.status === Image.Error || (tile.modelData.id in root.monitor.thumbnails && !root.monitor.thumbnails[tile.modelData.id])
                            ? "Preview unavailable" : "Loading…"
                        font.pixelSize: 11
                        color: Caelestia.muted
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        width: resolutionLabel.implicitWidth + 12
                        height: resolutionLabel.implicitHeight + 6
                        radius: 6
                        color: Qt.alpha(Caelestia.scrim, 0.7)
                        UiText {
                            id: resolutionLabel
                            anchors.centerIn: parent
                            text: tile.modelData.resolution
                            font.pixelSize: 11
                            color: Caelestia.darkPalette.text
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        border.width: tile.selected ? 2 : tile.hovered ? 1 : 0
                        border.color: tile.selected ? Caelestia.primary : Caelestia.outline
                    }
                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 8
                        width: 24
                        height: 24
                        radius: 12
                        color: Caelestia.primary
                        visible: tile.selected
                        MaterialIcon {
                            anchors.centerIn: parent
                            text: Symbols.check
                            font.pixelSize: 18
                            color: Caelestia.primaryInk
                        }
                    }
                }
            }
        }
        BusyIndicator {
            anchors.centerIn: parent
            running: root.monitor.searching
            visible: running
            palette.dark: Caelestia.primary
        }
        UiText {
            anchors.centerIn: parent
            width: parent.width
            visible: !root.monitor.searching && !grid.count
            text: root.monitor.error ? "Search unavailable. Try again."
                : root.monitor.searched ? "No wallpapers found. Try another search or resolution." : "Search for a wallpaper."
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 13
            color: Caelestia.muted
        }
    }
    UiText {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.monitor.error || root.monitor.downloadError || root.localError || (root.monitor.downloading
            ? "Downloading wallpaper…" : root.monitor.message)
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        color: root.monitor.error || root.monitor.downloadError || root.localError ? Caelestia.error : Caelestia.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 44
        radius: 12
        color: Caelestia.high

        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 4
            ActionTile {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                text: "Previous page"
                objectName: "wallhavenPrevious"
                glyph: Symbols.chevron_left
                iconOnly: true
                enabled: !root.monitor.searching && root.monitor.ready && root.monitor.page > 1
                onClicked: root.monitor.search(root.monitor.query, root.monitor.resolution, root.monitor.categories, root.monitor.sorting, root.monitor.page - 1)
            }
            UiText {
                Layout.minimumWidth: 44
                text: root.monitor.searching ? "…" : root.monitor.page + " / " + root.monitor.lastPage
                Accessible.name: root.monitor.searching ? "Searching wallpapers" : "Page " + root.monitor.page + " of " + root.monitor.lastPage
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 12
                color: Caelestia.muted
            }
            ActionTile {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                text: "Next page"
                objectName: "wallhavenNext"
                glyph: Symbols.chevron_right
                iconOnly: true
                enabled: !root.monitor.searching && root.monitor.ready && root.monitor.page < root.monitor.lastPage
                onClicked: root.monitor.search(root.monitor.query, root.monitor.resolution, root.monitor.categories, root.monitor.sorting, root.monitor.page + 1)
            }
            Item { Layout.fillWidth: true }
            ActionTile {
                objectName: "wallhavenDownload"
                Layout.preferredWidth: root.compact ? 32 : 122
                Layout.preferredHeight: 32
                text: "Download"
                glyph: Symbols.arrow_downward
                iconOnly: root.compact
                enabled: !!root.selection && !root.monitor.downloading && root.monitor.ready
                onClicked: root.downloadSelection(false)
            }
            ActionTile {
                objectName: "wallhavenApply"
                Layout.preferredWidth: root.compact ? 32 : 182
                Layout.preferredHeight: 32
                text: "Download and apply"
                glyph: Symbols.wallpaper
                iconOnly: root.compact
                selected: true
                enabled: !!root.selection && !root.monitor.downloading && root.monitor.ready
                onClicked: root.downloadSelection(true)
            }
            ActionTile {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                text: "View on Wallhaven"
                glyph: Symbols.open_in_new
                iconOnly: true
                enabled: !!root.selection
                onClicked: if (root.selection) Qt.openUrlExternally("https://wallhaven.cc/w/" + root.selection.id)
            }
        }
    }

    component Filter: ComboBox {
        id: control
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 30
        enabled: !root.monitor.searching
        textRole: "label"
        valueRole: "value"
        font.family: Typography.sans
        font.pixelSize: 12
        palette.text: Caelestia.text
        palette.buttonText: Caelestia.text
        palette.base: Caelestia.high
        palette.window: Caelestia.high
        palette.highlight: Caelestia.primaryContainer
        palette.highlightedText: Caelestia.text
        contentItem: UiText {
            text: control.displayText
            color: Caelestia.text
            font.pixelSize: 12
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        leftPadding: 10
        rightPadding: 28
        indicator: MaterialIcon {
            x: control.width - width - 8
            anchors.verticalCenter: parent.verticalCenter
            text: control.popup.visible ? Symbols.expand_less : Symbols.expand_more
            font.pixelSize: 18
            color: Caelestia.muted
        }
        background: Rectangle {
            radius: 10
            color: Caelestia.high
            border.width: control.visualFocus ? 2 : 0
            border.color: Caelestia.primary
        }
    }
}
