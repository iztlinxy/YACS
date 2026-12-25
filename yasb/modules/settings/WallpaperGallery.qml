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
        previewPopup.show(item)
    }
    function imageSource(item: var): string {
        return monitor.previews[item?.id ?? ""] || monitor.thumbnails[item?.id ?? ""] || ""
    }
    function imageAspect(item: var): real {
        const dimensions = /^(\d+)[x×](\d+)$/.exec(item?.resolution ?? "")
        return dimensions && Number(dimensions[1]) > 0 && Number(dimensions[2]) > 0 ? Number(dimensions[1]) / Number(dimensions[2]) : 16 / 9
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
        property bool actualSize: false
        width: Math.min(1000, parent.width - 24)
        height: Math.min(720, parent.height - 24)
        onClosed: root.monitor.preview(null)
        onActualSizeChanged: Qt.callLater(centerImage)

        function centerImage() {
            previewViewport.contentX = Math.max(0, (previewViewport.contentWidth - previewViewport.width) / 2)
            previewViewport.contentY = Math.max(0, (previewViewport.contentHeight - previewViewport.height) / 2)
        }
        function show(item: var) {
            wallpaper = item
            actualSize = false
            previewApply.checked = false
            root.monitor.preview(item)
            open()
        }
        function navigate(direction: int) {
            if (!grid.count) return
            grid.currentIndex = (grid.currentIndex + direction + grid.count) % grid.count
            wallpaper = root.selection
            actualSize = false
            root.monitor.preview(wallpaper)
        }
        Shortcut { sequence: "Left"; enabled: previewPopup.visible; onActivated: previewPopup.navigate(-1) }
        Shortcut { sequence: "Right"; enabled: previewPopup.visible; onActivated: previewPopup.navigate(1) }
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                MaterialIcon { text: Symbols.wallpaper; font.pixelSize: 20; color: Caelestia.muted }
                UiText {
                    Layout.fillWidth: true
                    text: "Wallhaven"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
                UiText {
                    text: "#" + (previewPopup.wallpaper?.id ?? "")
                    font.pixelSize: 12
                    color: Caelestia.muted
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
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 80
                color: Caelestia.low
                clip: true
                Flickable {
                    id: previewViewport
                    objectName: "wallhavenPreviewViewport"
                    anchors.fill: parent
                    contentWidth: Math.max(width, fullPreview.width)
                    contentHeight: Math.max(height, fullPreview.height)
                    interactive: previewPopup.actualSize
                    boundsBehavior: Flickable.StopAtBounds
                    Image {
                        id: fullPreview
                        objectName: "wallhavenPreviewImage"
                        width: previewPopup.actualSize ? implicitWidth / root.Screen.devicePixelRatio : previewViewport.width
                        height: previewPopup.actualSize ? implicitHeight / root.Screen.devicePixelRatio : previewViewport.height
                        x: Math.max(0, (previewViewport.width - width) / 2)
                        y: Math.max(0, (previewViewport.height - height) / 2)
                        source: previewPopup.visible ? root.imageSource(previewPopup.wallpaper) : ""
                        sourceSize: previewPopup.actualSize ? Qt.size(-1, -1) : Qt.size(2048, 2048)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        onStatusChanged: if (status === Image.Ready) Qt.callLater(previewPopup.centerImage)
                    }
                }
                ImageBadge {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    text: previewPopup.wallpaper?.resolution ?? ""
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    width: zoomControls.implicitWidth + 6
                    height: 34
                    radius: 12
                    color: Caelestia.surface
                    RowLayout {
                        id: zoomControls
                        anchors.centerIn: parent
                        spacing: 3
                        ActionTile {
                            objectName: "wallhavenZoomFit"
                            Layout.preferredWidth: 56
                            Layout.preferredHeight: 28
                            text: "Fit"
                            selected: !previewPopup.actualSize
                            onClicked: previewPopup.actualSize = false
                        }
                        ActionTile {
                            objectName: "wallhavenZoomActual"
                            Layout.preferredWidth: 66
                            Layout.preferredHeight: 28
                            text: "100 %"
                            selected: previewPopup.actualSize
                            onClicked: previewPopup.actualSize = true
                        }
                    }
                }
                ImageStatus { photo: fullPreview; wallpaper: previewPopup.wallpaper }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: previewPopup.width < 560 ? 2 : 3
                columnSpacing: 10
                rowSpacing: 4
                RowLayout {
                    Layout.row: 0
                    Layout.column: 0
                    Layout.fillWidth: true
                    spacing: 2
                    ActionTile {
                        objectName: "wallhavenPreviewPrevious"
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        text: "Previous wallpaper"
                        glyph: Symbols.chevron_left
                        iconOnly: true
                        enabled: grid.count > 1
                        onClicked: previewPopup.navigate(-1)
                    }
                    UiText { text: (grid.currentIndex + 1) + " / " + grid.count; font.pixelSize: 12; color: Caelestia.muted }
                    ActionTile {
                        objectName: "wallhavenPreviewNext"
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        text: "Next wallpaper"
                        glyph: Symbols.chevron_right
                        iconOnly: true
                        enabled: grid.count > 1
                        onClicked: previewPopup.navigate(1)
                    }
                    Item { Layout.fillWidth: true }
                }
                ApplyOption {
                    id: previewApply
                    objectName: "wallhavenPreviewApply"
                    Layout.row: previewPopup.width < 560 ? 1 : 0
                    Layout.column: previewPopup.width < 560 ? 0 : 1
                    Layout.columnSpan: previewPopup.width < 560 ? 2 : 1
                }
                ActionTile {
                    objectName: "wallhavenPreviewDownload"
                    Layout.row: 0
                    Layout.column: previewPopup.width < 560 ? 1 : 2
                    Layout.preferredWidth: previewApply.checked && previewPopup.width >= 560 ? 182 : 122
                    Layout.preferredHeight: 36
                    text: previewApply.checked && previewPopup.width >= 560 ? "Download and apply" : "Download"
                    glyph: Symbols.arrow_downward
                    selected: true
                    enabled: !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.choose(previewPopup.wallpaper, previewApply.checked)
                }
            }
        }
    }

    GalleryPopup {
        id: downloadPopup
        objectName: "wallhavenDownloadOptions"
        property var wallpaper: null
        property bool crop: true
        property bool returnToPreview: false
        readonly property bool validSize: cropWidth.acceptableInput && cropHeight.acceptableInput
            && Number(cropWidth.text) * Number(cropHeight.text) <= 40000000
        readonly property real aspect: validSize ? Number(cropWidth.text) / Number(cropHeight.text) : sourceAspect
        readonly property real sourceAspect: root.imageAspect(wallpaper)
        readonly property int screenWidth: Math.min(8192, Math.max(1, Math.round(root.Screen.width * root.Screen.devicePixelRatio)))
        readonly property int screenHeight: Math.min(8192, Math.max(1, Math.round(root.Screen.height * root.Screen.devicePixelRatio)))
        width: Math.min(640, parent.width - 24)
        implicitHeight: downloadForm.implicitHeight + topPadding + bottomPadding
        height: Math.min(parent.height - 24, implicitHeight)
        onClosed: {
            root.monitor.preview(null)
            if (returnToPreview) {
                returnToPreview = false
                Qt.callLater(() => {
                    previewPopup.open()
                    root.monitor.preview(previewPopup.wallpaper)
                })
            }
        }

        function choose(item: var, applyWallpaper: bool) {
            returnToPreview = previewPopup.visible
            previewPopup.close()
            wallpaper = item
            crop = true
            downloadApply.checked = applyWallpaper
            applyPreset(0)
            root.monitor.preview(item)
            open()
        }
        function applyPreset(index: int) {
            const sizes = [ [screenWidth, screenHeight], [1920, 1080], [2560, 1440], [2560, 1600], [3840, 2160] ]
            if (index < sizes.length) {
                cropWidth.text = String(sizes[index][0])
                cropHeight.text = String(sizes[index][1])
            }
            sizePreset.currentIndex = index
        }
        function save() {
            if (!wallpaper || (crop && !validSize) || !root.monitor.ready || root.monitor.downloading) return
            root.monitor.download(wallpaper, downloadApply.checked, crop ? Number(cropWidth.text) : 0, crop ? Number(cropHeight.text) : 0)
            returnToPreview = false
            close()
        }
        contentItem: ColumnLayout {
            id: downloadForm
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                MaterialIcon { text: Symbols.crop; font.pixelSize: 20; color: Caelestia.muted }
                UiText {
                    Layout.fillWidth: true
                    text: "Scale & crop"
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
                UiText { text: "#" + (downloadPopup.wallpaper?.id ?? ""); font.pixelSize: 12; color: Caelestia.muted }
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
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 60
                Layout.preferredHeight: 220
                Layout.maximumHeight: 260
                color: Caelestia.low
                clip: true
                Item {
                    id: cropImageArea
                    anchors.centerIn: parent
                    width: Math.min(parent.width, parent.height * downloadPopup.sourceAspect)
                    height: width / downloadPopup.sourceAspect
                    Image {
                        id: cropPhoto
                        objectName: "wallhavenCropImage"
                        anchors.fill: parent
                        source: downloadPopup.visible ? root.imageSource(downloadPopup.wallpaper) : ""
                        sourceSize: Qt.size(1280, 1280)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                    Item {
                        anchors.fill: parent
                        visible: downloadPopup.crop && downloadPopup.validSize
                        Rectangle { x: 0; width: cropFrame.x; height: parent.height; color: Qt.alpha(Caelestia.scrim, 0.58) }
                        Rectangle { x: cropFrame.x + cropFrame.width; width: parent.width - x; height: parent.height; color: Qt.alpha(Caelestia.scrim, 0.58) }
                        Rectangle { x: cropFrame.x; width: cropFrame.width; height: cropFrame.y; color: Qt.alpha(Caelestia.scrim, 0.58) }
                        Rectangle { x: cropFrame.x; y: cropFrame.y + cropFrame.height; width: cropFrame.width; height: parent.height - y; color: Qt.alpha(Caelestia.scrim, 0.58) }
                        Rectangle {
                            id: cropFrame
                            objectName: "wallhavenCropFrame"
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height * downloadPopup.aspect)
                            height: width / downloadPopup.aspect
                            color: "transparent"
                            border.width: 2
                            border.color: Caelestia.primary
                        }
                    }
                }
                ImageBadge {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    text: (downloadPopup.wallpaper?.resolution ?? "") + " · Original"
                }
                ImageStatus { photo: cropPhoto; wallpaper: downloadPopup.wallpaper }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: downloadPopup.width < 420 && downloadPopup.parent.height >= 580 ? 1 : 2
                uniformCellWidths: true
                columnSpacing: 12
                rowSpacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Save as"; color: Caelestia.muted; font.pixelSize: 12 }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        ModeButton {
                            objectName: "wallhavenKeepOriginal"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredHeight: 32
                            text: "Original"
                            selected: !downloadPopup.crop
                            onClicked: downloadPopup.crop = false
                        }
                        ModeButton {
                            objectName: "wallhavenScaleCrop"
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            Layout.preferredHeight: 32
                            text: "Fit"
                            selected: downloadPopup.crop
                            onClicked: downloadPopup.crop = true
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Output size"; color: Caelestia.muted; font.pixelSize: 12 }
                    Filter {
                        id: sizePreset
                        objectName: "wallhavenSizePreset"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 32
                        enabled: downloadPopup.crop
                        Accessible.name: "Output size preset"
                        model: [ { label: "My screen", value: "screen" }, { label: "Full HD · 1920 × 1080", value: "1080p" },
                            { label: "QHD · 2560 × 1440", value: "1440p" }, { label: "16:10 · 2560 × 1600", value: "16:10" },
                            { label: "4K · 3840 × 2160", value: "4k" }, { label: "Custom", value: "custom" } ]
                        onActivated: index => downloadPopup.applyPreset(index)
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Width · px"; color: Caelestia.muted; font.pixelSize: 12 }
                    Dimension {
                        id: cropWidth
                        objectName: "wallhavenCropWidth"
                        enabled: downloadPopup.crop
                        Accessible.name: "Crop width in pixels"
                        onTextEdited: sizePreset.currentIndex = 5
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Height · px"; color: Caelestia.muted; font.pixelSize: 12 }
                    Dimension {
                        id: cropHeight
                        objectName: "wallhavenCropHeight"
                        enabled: downloadPopup.crop
                        Accessible.name: "Crop height in pixels"
                        onTextEdited: sizePreset.currentIndex = 5
                    }
                }
            }
            UiText {
                objectName: "wallhavenOutputSummary"
                Layout.fillWidth: true
                text: !downloadPopup.crop ? (downloadPopup.wallpaper?.resolution ?? "") + " px · Original"
                    : downloadPopup.validSize ? cropWidth.text + " × " + cropHeight.text + " px · PNG · Centered crop"
                    : "Choose 1–8192 px per side, up to 40 megapixels."
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                color: !downloadPopup.crop || downloadPopup.validSize ? Caelestia.text : Caelestia.error
            }
            UiText { text: "The original is kept."; color: Caelestia.muted; font.pixelSize: 12 }
            RowLayout {
                Layout.fillWidth: true
                ActionTile {
                    objectName: "wallhavenDownloadBack"
                    Layout.preferredWidth: 110
                    Layout.preferredHeight: 36
                    text: downloadPopup.returnToPreview ? "Back" : "Cancel"
                    glyph: Symbols.arrow_back
                    onClicked: downloadPopup.close()
                }
                Item { Layout.fillWidth: true }
                ActionTile {
                    objectName: "wallhavenConfirmDownload"
                    Layout.preferredWidth: downloadApply.checked && downloadPopup.width >= 420 ? 182 : 122
                    Layout.preferredHeight: 36
                    text: downloadApply.checked && downloadPopup.width >= 420 ? "Download and apply" : "Download"
                    glyph: Symbols.arrow_downward
                    selected: true
                    enabled: (!downloadPopup.crop || downloadPopup.validSize) && !root.monitor.downloading && root.monitor.ready
                    onClicked: downloadPopup.save()
                }
            }
            ApplyOption { id: downloadApply; objectName: "wallhavenDownloadApply" }
        }
    }

    component ImageBadge: Rectangle {
        id: badge
        required property string text
        width: badgeContent.implicitWidth + 12
        height: badgeContent.implicitHeight + 6
        radius: 6
        color: Qt.alpha(Caelestia.scrim, 0.7)
        RowLayout {
            id: badgeContent
            anchors.centerIn: parent
            spacing: 4
            MaterialIcon { text: Symbols.straighten; font.pixelSize: 14; color: Caelestia.darkPalette.text }
            UiText { text: badge.text; font.pixelSize: 11; color: Caelestia.darkPalette.text }
        }
    }

    component ApplyOption: CheckBox {
        id: option
        text: "Apply after download"
        font.family: Typography.sans
        font.pixelSize: 12
        palette.windowText: Caelestia.text
        palette.highlight: Caelestia.primary
        palette.highlightedText: Caelestia.primaryInk
        padding: 0
        spacing: 6
        implicitHeight: 28
        background: Rectangle { radius: 6; color: "transparent"; border.width: option.visualFocus ? 2 : 0; border.color: Caelestia.primary }
        indicator: Rectangle {
            width: 18
            height: 18
            y: (option.height - height) / 2
            radius: 4
            color: option.checked ? Caelestia.primary : Caelestia.high
            border.width: option.checked ? 0 : 1
            border.color: option.visualFocus ? Caelestia.primary : Caelestia.outline
            MaterialIcon { anchors.centerIn: parent; text: Symbols.check; font.pixelSize: 14; color: Caelestia.primaryInk; visible: option.checked }
        }
        contentItem: UiText {
            text: option.text
            leftPadding: 26
            font.pixelSize: 12
            color: Caelestia.text
            verticalAlignment: Text.AlignVCenter
        }
    }

    component ModeButton: T.Button {
        id: mode
        property bool selected: false
        padding: 6
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.name: text
        Accessible.selected: selected
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        background: Rectangle {
            radius: 12
            color: mode.selected ? Caelestia.primaryContainer : mode.hovered ? Caelestia.highest : Caelestia.high
            border.width: mode.visualFocus ? 2 : 0
            border.color: Caelestia.primary
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 3; width: 16; height: 2; radius: 1; color: Caelestia.primary; visible: mode.selected }
        }
        contentItem: UiText {
            text: mode.text
            font.pixelSize: 12
            font.weight: mode.selected ? Font.DemiBold : Font.Normal
            color: Caelestia.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    component ImageStatus: Rectangle {
        id: status
        required property Image photo
        required property var wallpaper
        readonly property bool loading: root.monitor.previewing && root.monitor.loadingPreviewId === (wallpaper?.id ?? "")
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 10
        width: Math.min(parent.width - 20, statusRow.implicitWidth + 16)
        height: statusRow.implicitHeight + 12
        radius: 10
        color: Qt.alpha(Caelestia.surface, 0.94)
        visible: !!root.monitor.previewError || loading || photo.status !== Image.Ready
        RowLayout {
            id: statusRow
            anchors.fill: parent
            anchors.margins: 6
            spacing: 6
            BusyIndicator {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                visible: !root.monitor.previewError && status.photo.status !== Image.Error
                running: visible && status.visible
                palette.dark: Caelestia.primary
            }
            UiText {
                Layout.fillWidth: true
                text: root.monitor.previewError || (status.photo.status === Image.Error ? "Preview unavailable"
                    : status.loading ? "Loading full image…" : "Loading preview…")
                wrapMode: Text.WordWrap
                font.pixelSize: 12
                color: root.monitor.previewError ? Caelestia.error : Caelestia.muted
                Accessible.name: text
            }
            ActionTile {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                text: "Retry preview"
                glyph: Symbols.refresh
                iconOnly: true
                visible: !!root.monitor.previewError
                enabled: root.monitor.ready
                onClicked: root.monitor.preview(status.wallpaper)
            }
        }
    }

    component GalleryPopup: Popup {
        parent: Overlay.overlay
        anchors.centerIn: parent
        padding: 16
        modal: true
        focus: true
        onClosed: if (!previewPopup.visible && !downloadPopup.visible) grid.forceActiveFocus()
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
