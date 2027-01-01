pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../services"
import "../../settings"

Item {
    id: root
    required property string screenName
    signal revealRequested(Item item)
    readonly property bool dialogVisible: !!(galleryLoader.item as WallpaperGallery)?.dialogVisible
        || fonts.dialogVisible || folderSettings.dialogVisible
    property string currentWallpaper: ""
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

        FontSettings {
            id: fonts
            width: parent.width
            onRevealRequested: item => root.revealRequested(item)
        }

        WallpaperFolders {
            id: folderSettings
            objectName: "wallpaperFolders"
            width: parent.width
            onRevealRequested: item => root.revealRequested(item)
        }
    }
}
