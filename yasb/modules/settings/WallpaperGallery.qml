pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../services"
import "../../settings"

ColumnLayout {
    id: root
    property var monitor: Wallhaven
    readonly property bool dialogVisible: category.popup.visible || sorting.popup.visible || resolution.popup.visible || viewer.visible
    property bool filtersOpen: monitor.resolution !== "" || monitor.categories !== "111" || monitor.sorting !== "date_added"
    readonly property bool compact: width < 560
    signal backRequested()
    spacing: 8

    Component.onCompleted: {
        searchField.forceActiveFocus()
        if (!monitor.searched && !monitor.searching && !monitor.error) startSearch()
    }
    function startSearch() {
        monitor.search(searchField.text, resolution.currentValue ?? "", category.currentValue ?? "111",
            sorting.currentValue ?? "date_added", 1)
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        SettingsAction {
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
            visible: root.monitor.total > 0
            text: root.monitor.total.toLocaleString(Qt.locale(), "f", 0) + " results"
            color: Caelestia.muted
            font.pixelSize: 12
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        TextField {
            id: searchField
            objectName: "wallhavenQuery"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 40
            text: root.monitor.query
            placeholderText: root.compact ? "Search…" : "Search wallpapers…"
            Accessible.name: "Search Wallhaven"
            font.family: Typography.sans
            font.pixelSize: 13
            color: Caelestia.text
            placeholderTextColor: Caelestia.muted
            selectionColor: Caelestia.primaryContainer
            selectedTextColor: Caelestia.text
            selectByMouse: true
            leftPadding: 12
            rightPadding: 40
            SettingsAction {
                objectName: "wallhavenClear"
                anchors.right: parent.right
                anchors.rightMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                visible: searchField.text.length > 0
                iconOnly: true
                glyph: Symbols.close
                text: "Clear search"
                onClicked: { searchField.clear(); searchField.forceActiveFocus() }
            }
            onAccepted: root.startSearch()
            background: Rectangle {
                radius: 18
                color: Caelestia.high
                border.width: searchField.activeFocus ? 2 : 1
                border.color: searchField.activeFocus ? Caelestia.primary : Caelestia.divider
            }
        }
        SettingsAction {
            objectName: "wallhavenSearch"
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            text: "Search"
            iconOnly: true
            glyph: Symbols.search
            enabled: !root.monitor.searching && root.monitor.ready
            selected: true
            onClicked: root.startSearch()
        }
        SettingsAction {
            objectName: "wallhavenFilters"
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            text: "Filters"
            glyph: Symbols.tune
            iconOnly: true
            selected: root.filtersOpen || category.currentIndex > 0 || sorting.currentIndex > 0 || resolution.currentIndex > 0
            onClicked: root.filtersOpen = !root.filtersOpen
        }
    }
    RowLayout {
        Layout.fillWidth: true
        visible: root.filtersOpen
        spacing: 6
        WallhavenFilter {
            id: resolution
            objectName: "wallhavenResolution"
            Layout.fillWidth: true
            enabled: !root.monitor.searching
            Accessible.name: "Minimum resolution"
            model: [ { label: root.compact ? "Any size" : "Any resolution", value: "" },
                { label: "FHD+", value: "1920x1080" }, { label: "QHD+", value: "2560x1440" },
                { label: "4K+", value: "3840x2160" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.resolution))
        }
        WallhavenFilter {
            enabled: !root.monitor.searching
            id: category
            objectName: "wallhavenCategory"
            Layout.fillWidth: true
            Accessible.name: "Category"
            model: [ { label: "All categories", value: "111" }, { label: "General", value: "100" },
                { label: "Anime", value: "010" }, { label: "People", value: "001" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.categories))
        }
        WallhavenFilter {
            enabled: !root.monitor.searching
            id: sorting
            objectName: "wallhavenSorting"
            Layout.fillWidth: true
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
            readonly property int columns: width < 420 ? 1 : width < 720 ? 2 : width < 1100 ? 3 : width < 1440 ? 4 : 5
            readonly property int gap: 10
            cellWidth: Math.floor((width - 2) / columns)
            cellHeight: (cellWidth - gap) * 9 / 16 + gap
            currentIndex: -1
            activeFocusOnTab: true
            keyNavigationWraps: false
            onCountChanged: { currentIndex = count ? 0 : -1; positionViewAtBeginning() }
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            onContentYChanged: priority.restart()
            onCellHeightChanged: priority.restart()
            Timer {
                id: priority
                interval: 60
                onTriggered: {
                    const row = (grid.contentY - grid.originY) / grid.cellHeight
                    root.monitor.prioritizeThumbnails(Math.max(0, Math.floor(row)) * grid.columns,
                        Math.ceil(row + grid.height / grid.cellHeight) * grid.columns)
                }
            }
            Keys.onReturnPressed: (currentItem as WallhavenCard)?.clicked()
            Keys.onSpacePressed: (currentItem as WallhavenCard)?.clicked()
            delegate: WallhavenCard {
                width: grid.cellWidth - grid.gap
                height: grid.cellHeight - grid.gap
                monitor: root.monitor
                onRequested: (edit, apply) => {
                    grid.currentIndex = index
                    viewer.show(modelData, apply, edit)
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
                : root.monitor.searched ? "No wallpapers found. Try another search or category." : "Search for a wallpaper."
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 13
            color: Caelestia.muted
        }
    }
    UiText {
        Layout.fillWidth: true
        visible: text !== ""
        text: root.monitor.error || root.monitor.downloadError || (root.monitor.downloading
            ? "Downloading wallpaper…" : root.monitor.rateLimited
                ? "Wallhaven is limiting requests. Thumbnails will resume automatically." : root.monitor.message)
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        color: root.monitor.error || root.monitor.downloadError ? Caelestia.error : Caelestia.muted
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
    Rectangle {
        Layout.fillWidth: true
        visible: root.monitor.lastPage > 1 && grid.count > 0
        Layout.preferredHeight: 44
        radius: 12
        color: Caelestia.high

        RowLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 4
            Item { Layout.fillWidth: true }
            SettingsAction {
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
            SettingsAction {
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
        }
    }

    WallhavenViewer {
        id: viewer
        objectName: "wallhavenViewer"
        monitor: root.monitor
        wallpapers: root.monitor.results
        currentIndex: grid.currentIndex
        onSelectionRequested: index => grid.currentIndex = index
        onClosed: grid.forceActiveFocus()
    }
}
