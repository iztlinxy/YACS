pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../components"
import "../../services"
import "../../settings"

ColumnLayout {
    id: root
    property var monitor: Wallhaven
    readonly property bool dialogVisible: category.popup.visible || sorting.popup.visible || previewPopup.visible || downloadPopup.visible
    readonly property var selection: monitor.results[grid.currentIndex] ?? null
    readonly property bool compact: width < 560
    signal backRequested()
    spacing: 8

    Component.onCompleted: {
        searchField.forceActiveFocus()
        if (!monitor.searched && !monitor.searching && !monitor.error) startSearch()
    }
    function startSearch(page = 1) {
        monitor.search(searchField.text, "", category.currentValue ?? "111",
            sorting.currentValue ?? "date_added", page, true)
    }
    function downloadSelection(apply: bool) {
        if (selection) downloadPopup.choose(selection, apply)
    }
    function enlarge(item: var) {
        previewPopup.wallpaper = item
        monitor.preview(item)
        previewPopup.open()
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
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        TextField {
            id: searchField
            objectName: "wallhavenQuery"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 30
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
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            text: "Search"
            iconOnly: true
            glyph: Symbols.search
            enabled: !root.monitor.searching && root.monitor.ready
            selected: true
            onClicked: root.startSearch()
        }
        Filter {
            id: category
            objectName: "wallhavenCategory"
            Layout.preferredWidth: root.compact ? 106 : 140
            Accessible.name: "Category"
            model: [ { label: "All categories", value: "111" }, { label: "General", value: "100" },
                { label: "Anime", value: "010" }, { label: "People", value: "001" } ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === root.monitor.categories))
        }
        Filter {
            id: sorting
            objectName: "wallhavenSorting"
            Layout.preferredWidth: root.compact ? 90 : 116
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
            cellWidth: width / 2
            cellHeight: height / 2
            interactive: false
            currentIndex: -1
            onCountChanged: { currentIndex = count ? 0 : -1; positionViewAtBeginning() }
            boundsBehavior: Flickable.StopAtBounds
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
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                onClicked: { grid.currentIndex = index; root.enlarge(modelData) }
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
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: 8
                        width: resolutionBadge.implicitWidth + 12
                        height: resolutionBadge.implicitHeight + 6
                        radius: 6
                        color: Qt.alpha(Caelestia.scrim, 0.7)
                        RowLayout {
                            id: resolutionBadge
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialIcon {
                                text: Symbols.straighten
                                font.pixelSize: 14
                                color: Caelestia.darkPalette.text
                            }
                            UiText {
                                text: tile.modelData.resolution
                                font.pixelSize: 11
                                color: Caelestia.darkPalette.text
                            }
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
            ? "Downloading wallpaper…" : root.monitor.message)
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        color: root.monitor.error || root.monitor.downloadError ? Caelestia.error : Caelestia.muted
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
                onClicked: root.monitor.search(root.monitor.query, "", root.monitor.categories, root.monitor.sorting, root.monitor.page - 1)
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
                onClicked: root.monitor.search(root.monitor.query, "", root.monitor.categories, root.monitor.sorting, root.monitor.page + 1)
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

    GalleryPopup {
        id: previewPopup
        objectName: "wallhavenPreview"
        property var wallpaper: null
        width: Math.min(1000, parent.width - 24)
        height: Math.min(720, parent.height - 24)
        onClosed: root.monitor.preview(null)
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                UiText {
                    Layout.fillWidth: true
                    text: previewPopup.wallpaper?.resolution ?? "Wallpaper preview"
                    font.pixelSize: 18
                    color: Caelestia.text
                }
                ActionTile {
                    objectName: "wallhavenClosePreview"
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    text: "Close preview"
                    glyph: Symbols.close
                    iconOnly: true
                    onClicked: previewPopup.close()
                }
            }
            Image {
                id: fullPreview
                objectName: "wallhavenPreviewImage"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 80
                source: previewPopup.visible ? root.monitor.previews[previewPopup.wallpaper?.id ?? ""]
                    || root.monitor.thumbnails[previewPopup.wallpaper?.id ?? ""] || "" : ""
                sourceSize: Qt.size(2048, 2048)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                UiText {
                    anchors.centerIn: parent
                    visible: fullPreview.status !== Image.Ready
                    text: root.monitor.previewError || (fullPreview.status === Image.Error ? "Preview unavailable" : "Loading preview…")
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.pixelSize: 13
                    color: Caelestia.muted
                }
            }
            UiText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.monitor.previewError || (root.monitor.previewing ? "Loading full image…" : "")
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                color: root.monitor.previewError ? Caelestia.error : Caelestia.muted
            }
            RowLayout {
                Layout.fillWidth: true
                ActionTile {
                    Layout.fillWidth: true
                    text: "Download"
                    glyph: Symbols.arrow_downward
                    enabled: !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.choose(previewPopup.wallpaper, false)
                }
                ActionTile {
                    Layout.fillWidth: true
                    text: "Download and apply"
                    glyph: Symbols.wallpaper
                    iconOnly: previewPopup.width < 400
                    selected: true
                    enabled: !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.choose(previewPopup.wallpaper, true)
                }
            }
        }
    }

    GalleryPopup {
        id: downloadPopup
        objectName: "wallhavenDownloadOptions"
        property var wallpaper: null
        property bool apply: false
        readonly property bool validSize: cropWidth.acceptableInput && cropHeight.acceptableInput
            && Number(cropWidth.text) * Number(cropHeight.text) <= 40000000
        readonly property real aspect: validSize ? Number(cropWidth.text) / Number(cropHeight.text) : 16 / 9
        width: Math.min(460, parent.width - 24)
        implicitHeight: downloadForm.implicitHeight + topPadding + bottomPadding

        function choose(item: var, applyWallpaper: bool) {
            wallpaper = item
            apply = applyWallpaper
            cropWidth.text = String(Math.min(8192, Math.max(1, Math.round(root.Screen.width * root.Screen.devicePixelRatio))))
            cropHeight.text = String(Math.min(8192, Math.max(1, Math.round(root.Screen.height * root.Screen.devicePixelRatio))))
            open()
        }
        function save(crop: bool) {
            if (!wallpaper || (crop && !validSize) || !root.monitor.ready || root.monitor.downloading) return
            root.monitor.download(wallpaper, apply, crop ? Number(cropWidth.text) : 0, crop ? Number(cropHeight.text) : 0)
            close()
            previewPopup.close()
        }
        contentItem: ColumnLayout {
            id: downloadForm
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                UiText {
                    Layout.fillWidth: true
                    text: downloadPopup.apply ? "Download and apply" : "Download wallpaper"
                    font.pixelSize: 18
                    color: Caelestia.text
                }
                ActionTile {
                    objectName: "wallhavenCancelDownload"
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    text: "Cancel download"
                    glyph: Symbols.close
                    iconOnly: true
                    onClicked: downloadPopup.close()
                }
            }
            UiText {
                Layout.fillWidth: true
                text: "Scale and crop to fit your screen? Choose a size or keep the original."
                wrapMode: Text.WordWrap
                font.pixelSize: 13
                color: Caelestia.text
            }
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    UiText { text: "Width (px)"; color: Caelestia.muted; font.pixelSize: 12 }
                    Dimension { id: cropWidth; objectName: "wallhavenCropWidth"; Accessible.name: "Crop width in pixels" }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    UiText { text: "Height (px)"; color: Caelestia.muted; font.pixelSize: 12 }
                    Dimension { id: cropHeight; objectName: "wallhavenCropHeight"; Accessible.name: "Crop height in pixels" }
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 150
                Rectangle {
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height * downloadPopup.aspect)
                    height: width / downloadPopup.aspect
                    color: Caelestia.low
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: downloadPopup.visible ? root.monitor.previews[downloadPopup.wallpaper?.id ?? ""]
                            || root.monitor.thumbnails[downloadPopup.wallpaper?.id ?? ""] || "" : ""
                        sourceSize: Qt.size(640, 640)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }
            UiText {
                Layout.fillWidth: true
                text: downloadPopup.validSize ? "The image is scaled proportionally and cropped at the center. The original is kept."
                    : "Enter dimensions from 1 to 8192 pixels, up to 40 megapixels."
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                color: downloadPopup.validSize ? Caelestia.muted : Caelestia.error
            }
            RowLayout {
                Layout.fillWidth: true
                ActionTile {
                    objectName: "wallhavenKeepOriginal"
                    Layout.fillWidth: true
                    text: "Original"
                    glyph: Symbols.arrow_downward
                    enabled: !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.save(false)
                }
                ActionTile {
                    objectName: "wallhavenScaleCrop"
                    Layout.fillWidth: true
                    text: "Scale & crop"
                    glyph: Symbols.crop
                    selected: true
                    enabled: downloadPopup.validSize && !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.save(true)
                }
            }
        }
    }

    component GalleryPopup: Popup {
        parent: Overlay.overlay
        anchors.centerIn: parent
        padding: 16
        modal: true
        focus: true
        onClosed: grid.forceActiveFocus()
        background: Rectangle {
            radius: 20
            color: Caelestia.surface
            border.color: Caelestia.divider
        }
    }

    component Dimension: TextField {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: 34
        selectByMouse: true
        validator: IntValidator { bottom: 1; top: 8192 }
        inputMethodHints: Qt.ImhDigitsOnly
        font.family: Typography.sans
        font.pixelSize: 13
        color: Caelestia.text
        selectionColor: Caelestia.primaryContainer
        selectedTextColor: Caelestia.text
        background: Rectangle { radius: 10; color: Caelestia.high }
    }

    component Filter: ComboBox {
        id: control
        Layout.fillWidth: false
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
