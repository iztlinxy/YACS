pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb.Themes
import "../../services"
import "../../settings"

Item {
    id: root
    required property string screenName
    required property Theme theme
    signal revealRequested(Item item)
    readonly property bool dialogVisible: !!(galleryLoader.item as WallpaperGallery)?.dialogVisible
        || !!openFontPicker?.popup.visible || folderSettings.dialogVisible
    readonly property size dialogBounds: Qt.size(Window.width - 20, Window.height - 20)
    property string currentWallpaper: ""
    property ComboBox openFontPicker: null
    property bool browsingWallpapers: false
    property real viewportHeight: Math.max(240, Window.height - 140)
    implicitHeight: browsingWallpapers ? viewportHeight : appearance.implicitHeight

    Component.onCompleted: updateWallpaper()
    onBrowsingWallpapersChanged: root.revealRequested(root)

    function goBack(): bool {
        if (!browsingWallpapers) return false
        browsingWallpapers = false
        Qt.callLater(() => wallpaperButton.forceActiveFocus())
        return true
    }

    function updateWallpaper() {
        currentWallpaper = WallpaperCatalog.currentPathForScreen(screenName)
    }

    Connections {
        target: WallpaperCatalog
        function onImagesChanged() { root.updateWallpaper() }
        function onCurrentChanged() { root.updateWallpaper() }
        function onWallpaperSet(path: string) { root.currentWallpaper = path }
    }

    Loader {
        id: galleryLoader
        anchors.fill: parent
        active: root.browsingWallpapers
        visible: active
        sourceComponent: WallpaperGallery {
            objectName: "wallpaperGallery"
            onBackRequested: root.goBack()
        }
    }

    Column {
        id: appearance
        objectName: "wallpaperAppearance"
        width: root.width
        visible: !root.browsingWallpapers
        spacing: 12

        Rectangle {
            id: preview
            width: Math.min(parent.width, Math.max(260, parent.width * 0.79), 540)
            height: Math.round(width * 9 / 16)
            anchors.horizontalCenter: parent.horizontalCenter
            radius: 14
            color: Caelestia.surface
            visible: Desktop.enabled("wallpaperPreview")

            Image {
                id: photo
                anchors.fill: parent
                source: root.visible && preview.visible ? WallpaperCatalog.imageUrl(root.currentWallpaper) : ""
                sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))
                fillMode: Image.PreserveAspectCrop
                clip: true
                cache: false
                asynchronous: true
            }

            UiText {
                anchors.centerIn: parent
                visible: photo.status !== Image.Ready
                text: photo.status === Image.Loading ? "Loading previewâ€¦" : "Wallpaper preview unavailable"
                font.pixelSize: 14
                color: Caelestia.muted
            }
        }

        SettingsAction {
            id: wallpaperButton
            objectName: "openWallpapers"
            width: Math.min(parent.width, 150)
            height: 40
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Wallpapers"
            glyph: Symbols.wallpaper
            onClicked: root.browsingWallpapers = true
        }

        SettingsSurface {
            width: parent.width
            height: wallpaperRows.implicitHeight

            Column {
                id: wallpaperRows
                width: parent.width

                SettingRow {
                    id: darkThemeRow
                    objectName: "darkTheme"
                    width: parent.width
                    text: "Dark Theme"
                    description: Caelestia.automaticMode ? "Follows wallpaper brightness" : ""
                    selected: Caelestia.darkTheme
                    grouped: true
                    onClicked: Caelestia.toggleMode()
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(darkThemeRow)
                }
                Rectangle {
                    x: 10
                    width: parent.width - 20
                    height: 1
                    color: Caelestia.divider
                }
                SettingRow {
                    id: followBrightness
                    width: parent.width
                    grouped: true
                    text: "Follow wallpaper brightness"
                    selected: Caelestia.automaticMode
                    onClicked: Desktop.save(Object.assign({}, Desktop.overrides, {
                        smartMode: !Caelestia.automaticMode, darkTheme: Caelestia.darkTheme
                    }))
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(followBrightness)
                }
                ColourSchemePicker {
                    width: parent.width
                    onRevealRequested: item => root.revealRequested(item)
                }
                Column {
                    id: paletteSection
                    width: parent.width
                    bottomPadding: paletteHeader.checked ? 12 : 0

                    SettingsButton {
                        id: paletteHeader
                        objectName: "paletteToggle"
                        width: parent.width
                        height: 46
                        text: "Colour palettes"
                        glyph: Symbols.palette
                        trailingGlyph: checked ? Symbols.expand_less : Symbols.expand_more
                        checkable: true
                        Accessible.expanded: checked
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(paletteHeader)
                    }

                    GridLayout {
                        width: paletteSection.width - 24
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: paletteHeader.checked
                        columns: width >= 540 ? 2 : 1
                        uniformCellWidths: true
                        columnSpacing: 10
                        rowSpacing: 10

                        PalettePreview {
                            objectName: "lightPalette"
                            title: "Light palette"
                            colors: Caelestia.lightPalette
                            active: !Caelestia.darkTheme
                        }
                        PalettePreview {
                            objectName: "darkPalette"
                            title: "Dark palette"
                            colors: Caelestia.darkPalette
                            active: Caelestia.darkTheme
                        }
                    }
                }
                Rectangle {
                    x: 10
                    width: parent.width - 20
                    height: 1
                    color: Caelestia.divider
                }
                SettingRow {
                    id: wallpaperRow
                    width: parent.width
                    text: "Display wallpaper"
                    selected: Desktop.enabled("wallpaperPreview")
                    grouped: true
                    onClicked: Desktop.toggle("wallpaperPreview")
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(wallpaperRow)
                }
            }
        }

        component PalettePreview: Rectangle {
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

        SettingsSurface {
            width: parent.width
            implicitHeight: fontCard.implicitHeight

            Column {
                id: fontCard
                width: parent.width
                bottomPadding: fontHeader.checked ? 12 : 0

                SettingsButton {
                    id: fontHeader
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
                                    height: Math.min(252, choices.contentHeight + 12, Math.max(80, root.dialogBounds.height - 20))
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

        WallpaperFolders {
            id: folderSettings
            objectName: "wallpaperFolders"
            width: parent.width
            onRevealRequested: item => root.revealRequested(item)
        }
    }
}
