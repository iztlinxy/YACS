pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../settings"

Popup {
    id: root
    required property var monitor
    property var wallpapers: []
    property int currentIndex: -1
    property var wallpaper: null
    property bool editing: false
    property real zoom: 1
    property bool actualSize: false
    readonly property bool immersive: cinema.visible
    function fit() {
        actualSize = false
        zoom = 1
        centerImage()
    }
    function magnify(factor: real) {
        const current = actualSize ? fullPreview.width / Math.max(1, fullPreview.fittedWidth) : zoom
        actualSize = false
        zoom = Math.min(12, Math.max(1, current * factor))
        Qt.callLater(centerImage)
    }
    function toggleScreen() {
        if (immersive) cinema.hide()
        else cinema.showFullScreen()
    }
    property bool crop: true
    property real cropX: 0.5
    property real cropY: 0.5
    readonly property bool sidePanel: editing && width >= 700
    readonly property bool validSize: cropWidth.acceptableInput && cropHeight.acceptableInput
        && Number(cropWidth.text) * Number(cropHeight.text) <= 40000000
    readonly property real sourceAspect: imageAspect(wallpaper)
    readonly property real outputAspect: validSize ? Number(cropWidth.text) / Number(cropHeight.text) : sourceAspect
    readonly property int screenWidth: Math.min(8192, Math.max(1, Math.round(Screen.width * Screen.devicePixelRatio)))
    readonly property int screenHeight: Math.min(8192, Math.max(1, Math.round(Screen.height * Screen.devicePixelRatio)))
    signal selectionRequested(int index)

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Math.min(1000, parent.width - 24)
    height: Math.min(720, parent.height - 24)
    padding: 16
    modal: true
    focus: true
    closePolicy: Popup.CloseOnPressOutside
    onClosed: { cinema.hide(); monitor.preview(null) }
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Desktop.feedbackMs }
        NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: Desktop.selectionMs; easing.type: Easing.OutCubic }
    }
    onActualSizeChanged: Qt.callLater(centerImage)
    onEditingChanged: fit()
    onOpened: if (editing) cropTab.forceActiveFocus(); else previewTab.forceActiveFocus()

    function imageSource(item: var): string {
        return monitor.previews[item?.id ?? ""] || monitor.thumbnails[item?.id ?? ""] || ""
    }
    function imageAspect(item: var): real {
        const dimensions = /^(\d+)[x×](\d+)$/.exec(item?.resolution ?? "")
        return dimensions && Number(dimensions[1]) > 0 && Number(dimensions[2]) > 0 ? Number(dimensions[1]) / Number(dimensions[2]) : 16 / 9
    }
    function setPosition(x: real, y: real) {
        cropX = Math.round(Math.max(0, Math.min(1, x)) * 10000) / 10000
        cropY = Math.round(Math.max(0, Math.min(1, y)) * 10000) / 10000
    }
    function centerImage() {
        previewViewport.contentX = Math.max(0, (previewViewport.contentWidth - previewViewport.width) / 2)
        previewViewport.contentY = Math.max(0, (previewViewport.contentHeight - previewViewport.height) / 2)
    }
    function show(item: var, applyWallpaper: bool, edit: bool) {
        wallpaper = item
        fit()
        crop = true
        setPosition(0.5, 0.5)
        applyOption.checked = applyWallpaper
        applyPreset(0)
        editing = edit
        monitor.preview(item)
        open()
    }
    function navigate(direction: int) {
        if (!wallpapers.length) return
        const next = (currentIndex + direction + wallpapers.length) % wallpapers.length
        selectionRequested(next)
        wallpaper = wallpapers[next]
        fit()
        setPosition(0.5, 0.5)
        monitor.preview(wallpaper)
    }
    function applyPreset(index: int) {
        const sizes = [ [screenWidth, screenHeight], [1920, 1080], [2560, 1440], [2560, 1600], [3840, 2160] ]
        if (index < sizes.length) {
            cropWidth.text = String(sizes[index][0])
            cropHeight.text = String(sizes[index][1])
            setPosition(0.5, 0.5)
        }
        sizePreset.currentIndex = index
    }
    function save() {
        if (!editing) { editing = true; return }
        if (!wallpaper || (crop && !validSize) || !monitor.ready || monitor.downloading) return
        monitor.download(wallpaper, applyOption.checked, crop ? Number(cropWidth.text) : 0,
            crop ? Number(cropHeight.text) : 0, cropX, cropY)
        close()
    }

    Window {
        id: cinema
        objectName: "wallhavenCinema"
        transientParent: root.parent.Window.window
        screen: Application.screens.find(display => display.name === root.parent.Screen.name) ?? null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        color: Caelestia.scrim
        onVisibleChanged: {
            if (visible) {
                controls.restart()
                requestActivate()
            } else if (root.visible) {
                root.parent.Window.window.requestActivate()
            }
            Qt.callLater(root.centerImage)
        }
        Shortcut { sequence: "Esc"; enabled: cinema.visible; onActivated: cinema.hide() }
        Shortcut { sequence: "F11"; enabled: cinema.visible; onActivated: cinema.hide() }
        Shortcut { sequence: "Left"; enabled: cinema.visible; onActivated: root.navigate(-1) }
        Shortcut { sequence: "Right"; enabled: cinema.visible; onActivated: root.navigate(1) }
    }
    Shortcut { sequence: "F11"; enabled: root.visible && !root.editing && !root.immersive; onActivated: root.toggleScreen() }
    Shortcut { sequence: "Left"; enabled: root.visible && !root.editing && !root.immersive; onActivated: root.navigate(-1) }
    Shortcut { sequence: "Right"; enabled: root.visible && !root.editing && !root.immersive; onActivated: root.navigate(1) }
    Shortcut {
        sequence: "Esc"
        enabled: root.visible && !root.immersive && !sizePreset.popup.visible
        onActivated: if (root.editing) root.editing = false; else root.close()
    }
    background: Rectangle { radius: 20; color: Caelestia.surface; border.color: Caelestia.divider }
    contentItem: ColumnLayout {
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            MaterialIcon { text: Symbols.wallpaper; font.pixelSize: 20; color: Caelestia.muted }
            UiText { Layout.fillWidth: true; text: "Wallhaven"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Caelestia.text }
            UiText { text: "#" + (root.wallpaper?.id ?? ""); font.pixelSize: 12; color: Caelestia.muted }
            SettingsAction {
                objectName: "wallhavenCloseViewer"
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                text: "Close viewer"
                glyph: Symbols.close
                iconOnly: true
                onClicked: root.close()
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            ModeButton {
                id: previewTab
                objectName: "wallhavenViewPreview"
                Layout.preferredWidth: 120
                Layout.preferredHeight: 32
                text: "Preview"
                selected: !root.editing
                onClicked: root.editing = false
            }
            ModeButton {
                id: cropTab
                objectName: "wallhavenViewCrop"
                Layout.preferredWidth: 120
                Layout.preferredHeight: 32
                text: "Scale & crop"
                selected: root.editing
                onClicked: root.editing = true
            }
            Item { Layout.fillWidth: true }
        }
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: root.sidePanel ? 2 : 1
            columnSpacing: 12
            rowSpacing: 8
            Item {
                id: previewSlot
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                Layout.minimumHeight: root.editing ? 60 : 100
                Rectangle {
                    parent: root.immersive ? cinema.contentItem : previewSlot
                    anchors.fill: parent
                    color: root.immersive ? Caelestia.scrim : Caelestia.low
                    clip: true
                    Flickable {
                        id: previewViewport
                        objectName: "wallhavenPreviewViewport"
                        anchors.fill: parent
                        visible: !root.editing
                        contentWidth: Math.max(width, fullPreview.width)
                        contentHeight: Math.max(height, fullPreview.height)
                        interactive: root.actualSize || root.zoom > 1
                        acceptedButtons: Qt.LeftButton
                        WheelHandler {
                            target: null
                            onWheel: event => {
                                root.magnify(Math.pow(1.2, event.angleDelta.y / 120))
                                event.accepted = true
                            }
                        }
                        TapHandler {
                            onDoubleTapped: {
                                if (root.actualSize || root.zoom > 1) root.fit()
                                else root.actualSize = true
                            }
                        }
                        boundsBehavior: Flickable.StopAtBounds
                        Image {
                            id: fullPreview
                            objectName: "wallhavenPreviewImage"
                            readonly property real fittedWidth: Math.min(previewViewport.width, previewViewport.height * root.sourceAspect)
                            width: root.actualSize ? implicitWidth / Screen.devicePixelRatio : fittedWidth * root.zoom
                            height: root.actualSize ? implicitHeight / Screen.devicePixelRatio : width / root.sourceAspect
                            x: Math.max(0, (previewViewport.width - width) / 2)
                            y: Math.max(0, (previewViewport.height - height) / 2)
                            source: root.visible && !root.editing ? root.imageSource(root.wallpaper) : ""
                            sourceSize: root.actualSize || root.zoom > 1 || root.immersive ? Qt.size(-1, -1) : Qt.size(2048, 2048)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Desktop.feedbackMs } }
                            onStatusChanged: if (status === Image.Ready) Qt.callLater(root.centerImage)
                        }
                    }
                    Item {
                        objectName: "wallhavenCropImageArea"
                        visible: root.editing
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height * root.sourceAspect)
                        height: width / root.sourceAspect
                        Image {
                            id: cropPhoto
                            objectName: "wallhavenCropImage"
                            anchors.fill: parent
                            source: root.visible && root.editing ? root.imageSource(root.wallpaper) : ""
                            sourceSize: Qt.size(1600, 1600)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                        }
                        WallpaperCropFrame {
                            anchors.fill: parent
                            visible: root.crop && root.validSize
                            cropX: root.cropX
                            cropY: root.cropY
                            outputAspect: root.outputAspect
                            showGrid: gridOption.checked
                            onPositionRequested: (x, y) => root.setPosition(x, y)
                        }
                    }
                    ImageBadge {
                        visible: root.editing || (parent.width > 420 && (!root.immersive || controls.running))
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: 10
                        text: (root.wallpaper?.resolution ?? "") + (root.editing ? " · Original" : "")
                    }
                    HoverHandler { onPointChanged: if (root.immersive) controls.restart() }
                    Timer { id: controls; interval: 2600 }
                    Row {
                        anchors.centerIn: parent
                        width: parent.width - 32
                        visible: root.immersive && controls.running
                        spacing: width - 80
                        SettingsAction { width: 40; height: 40; iconOnly: true; text: "Previous"; glyph: Symbols.chevron_left; onClicked: root.navigate(-1) }
                        SettingsAction { width: 40; height: 40; iconOnly: true; text: "Next"; glyph: Symbols.chevron_right; onClicked: root.navigate(1) }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 10
                        visible: !root.editing && (!root.immersive || controls.running || zoomHover.hovered)
                        HoverHandler { id: zoomHover }
                        width: zoomControls.implicitWidth + 6
                        height: 34
                        radius: 12
                        color: Caelestia.surface
                        RowLayout {
                            id: zoomControls
                            anchors.centerIn: parent
                            spacing: 3
                            ZoomButton {
                                objectName: "wallhavenZoomOut"
                                text: "Zoom out"
                                contentItem: UiText {
                                    text: "−"
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    font.pixelSize: 20
                                    color: Caelestia.primary
                                }
                                onClicked: root.magnify(1 / 1.2)
                            }
                            SettingsAction {
                                objectName: "wallhavenZoomFit"
                                Layout.preferredWidth: 56
                                Layout.preferredHeight: 28
                                text: "Fit"
                                selected: !root.actualSize && root.zoom === 1
                                onClicked: root.fit()
                            }
                            SettingsAction {
                                objectName: "wallhavenZoomActual"
                                Layout.preferredWidth: 66
                                Layout.preferredHeight: 28
                                text: "100 %"
                                selected: root.actualSize
                                onClicked: root.actualSize = true
                            }
                            ZoomButton { objectName: "wallhavenZoomIn"; glyph: Symbols.add; text: "Zoom in"; onClicked: root.magnify(1.2) }
                            ZoomButton {
                                objectName: "wallhavenFullscreen"
                                glyph: root.immersive ? Symbols.close : Symbols.desktop_windows
                                text: root.immersive ? "Exit full screen" : "Full screen"
                                onClicked: root.toggleScreen()
                            }
                        }
                    }
                    ImageStatus { photo: root.editing ? cropPhoto : fullPreview; wallpaper: root.wallpaper }
                }
            }
            GridLayout {
                objectName: "wallhavenViewerSettings"
                visible: root.editing
                Layout.fillWidth: !root.sidePanel
                Layout.fillHeight: root.sidePanel
                Layout.preferredWidth: root.sidePanel ? 240 : -1
                Layout.minimumWidth: 0
                columns: root.sidePanel ? 1 : 2
                uniformCellWidths: true
                columnSpacing: 8
                rowSpacing: 6
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Save as"; color: Caelestia.muted; font.pixelSize: 12 }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        ModeButton { objectName: "wallhavenKeepOriginal"; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredHeight: 30; text: "Original"; selected: !root.crop; onClicked: root.crop = false }
                        ModeButton { objectName: "wallhavenScaleCrop"; Layout.fillWidth: true; Layout.minimumWidth: 0; Layout.preferredHeight: 30; text: "Fit"; selected: root.crop; onClicked: root.crop = true }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText { text: "Output size"; color: Caelestia.muted; font.pixelSize: 12 }
                    WallhavenFilter {
                        id: sizePreset
                        objectName: "wallhavenSizePreset"
                        Layout.fillWidth: true
                        enabled: root.crop
                        opacity: enabled ? 1 : 0.45
                        Accessible.name: "Output size preset"
                        model: [ { label: "My screen", value: "screen" }, { label: "1920 × 1080", value: "1080p" },
                            { label: "2560 × 1440", value: "1440p" }, { label: "2560 × 1600", value: "16:10" },
                            { label: "3840 × 2160", value: "4k" }, { label: "Custom", value: "custom" } ]
                        onActivated: index => root.applyPreset(index)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.columnSpan: root.sidePanel ? 1 : 2
                    spacing: 8
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        UiText { text: "Width · px"; color: Caelestia.muted; font.pixelSize: 12 }
                        Dimension { id: cropWidth; objectName: "wallhavenCropWidth"; enabled: root.crop; opacity: enabled ? 1 : 0.45; Accessible.name: "Crop width in pixels"; onTextEdited: sizePreset.currentIndex = 5 }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        UiText { text: "Height · px"; color: Caelestia.muted; font.pixelSize: 12 }
                        Dimension { id: cropHeight; objectName: "wallhavenCropHeight"; enabled: root.crop; opacity: enabled ? 1 : 0.45; Accessible.name: "Crop height in pixels"; onTextEdited: sizePreset.currentIndex = 5 }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.columnSpan: root.sidePanel ? 1 : 2
                    spacing: 4
                    UiText {
                        objectName: "wallhavenOutputSummary"
                        Layout.fillWidth: true
                        text: !root.crop ? (root.wallpaper?.resolution ?? "") + " px · Original"
                            : root.validSize ? cropWidth.text + " × " + cropHeight.text + " px · PNG" : "Choose 1–8192 px per side, up to 40 megapixels."
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        color: !root.crop || root.validSize ? Caelestia.text : Caelestia.error
                    }
                    UiText { text: "The original is kept."; font.pixelSize: 12; color: Caelestia.muted }
                }
                ApplyOption { id: gridOption; objectName: "wallhavenCropGrid"; text: "Grid"; checked: true; enabled: root.crop }
                SettingsAction {
                    objectName: "wallhavenCenterCrop"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    text: "Center"
                    glyph: Symbols.crop
                    enabled: root.crop && root.validSize
                    onClicked: root.setPosition(0.5, 0.5)
                }
                Item { visible: root.sidePanel; Layout.fillHeight: true }
            }
        }
        GridLayout {
            Layout.fillWidth: true
            columns: root.width < 560 ? 2 : 3
            columnSpacing: 8
            rowSpacing: 4
            RowLayout {
                Layout.row: 0
                Layout.column: 0
                Layout.fillWidth: true
                spacing: 2
                SettingsAction { objectName: "wallhavenPreviewPrevious"; visible: !root.editing; Layout.preferredWidth: 32; Layout.preferredHeight: 32; text: "Previous wallpaper"; glyph: Symbols.chevron_left; iconOnly: true; enabled: root.wallpapers.length > 1; onClicked: root.navigate(-1) }
                UiText { visible: !root.editing; text: (root.currentIndex + 1) + " / " + root.wallpapers.length; font.pixelSize: 12; color: Caelestia.muted }
                SettingsAction { objectName: "wallhavenPreviewNext"; visible: !root.editing; Layout.preferredWidth: 32; Layout.preferredHeight: 32; text: "Next wallpaper"; glyph: Symbols.chevron_right; iconOnly: true; enabled: root.wallpapers.length > 1; onClicked: root.navigate(1) }
                SettingsAction { objectName: "wallhavenViewerBack"; visible: root.editing; Layout.preferredWidth: 100; Layout.preferredHeight: 36; text: "Back"; glyph: Symbols.arrow_back; onClicked: root.editing = false }
                Item { Layout.fillWidth: true }
            }
            ApplyOption {
                id: applyOption
                objectName: "wallhavenViewerApply"
                Layout.row: root.width < 560 ? 1 : 0
                Layout.column: root.width < 560 ? 0 : 1
                Layout.columnSpan: root.width < 560 ? 2 : 1
            }
            SettingsAction {
                objectName: "wallhavenViewerDownload"
                Layout.row: 0
                Layout.column: root.width < 560 ? 1 : 2
                Layout.preferredWidth: applyOption.checked && root.width >= 560 ? 182 : 122
                Layout.preferredHeight: 36
                text: applyOption.checked && root.width >= 560 ? "Download and apply" : "Download"
                glyph: Symbols.arrow_downward
                selected: true
                enabled: (!root.editing || !root.crop || root.validSize) && !root.monitor.downloading && root.monitor.ready
                onClicked: root.save()
            }
        }
    }

    component ZoomButton: SettingsAction {
        Layout.preferredWidth: 30
        Layout.preferredHeight: 28
        iconOnly: true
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
            SettingsAction {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                text: "Retry preview"
                glyph: Symbols.refresh
                iconOnly: true
                visible: !!root.monitor.previewError || status.photo.status === Image.Error
                enabled: root.monitor.ready && !root.monitor.previewing
                onClicked: root.monitor.retryPreview()
            }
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
}
