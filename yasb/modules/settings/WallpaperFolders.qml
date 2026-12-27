pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts
import Yasb
import "../../services" as Services
import "../../settings"

SettingsSurface {
    id: root
    signal revealRequested(Item item)
    property string message: ""
    property bool invalid: false
    property string selectedKind: "library"
    property Item returnFocus: null
    readonly property bool dialogVisible: folderPicker.visible
    readonly property string libraryFolder: Desktop.wallpaperFolder || Environment.value("YASB_WALLPAPERS_PATH").trim()
    implicitHeight: content.implicitHeight + 32

    function browse(kind: string, origin: Item) {
        selectedKind = kind
        returnFocus = origin
        const path = kind === "library" ? libraryFolder : Desktop.wallhavenDownloadFolder
        folderPicker.currentFolder = Services.WallpaperCatalog.imageUrl(
            FileStore.resolve(path || Desktop.wallhavenDownloadFolder))
        folderPicker.open()
    }

    function saveFolder(kind: string, path: string) {
        invalid = !Desktop.setWallpaperFolders(
            kind === "library" ? path : Desktop.wallpaperFolder,
            kind === "downloads" ? path : Desktop.overrides.wallhavenDownloadFolder ?? "")
        message = invalid ? "This folder could not be selected. Choose another folder."
            : Desktop.warning || (path ? "Folder updated." : "Default folder restored.")
    }

    function selectFolder(folder: url) {
        saveFolder(selectedKind, FileStore.resolve(folder.toString()))
    }

    FolderDialog {
        id: folderPicker
        objectName: "wallpaperFolderPicker"
        parentWindow: root.Window.window
        title: root.selectedKind === "library" ? "Choose a wallpaper library" : "Choose a Wallhaven download folder"
        onAccepted: root.selectFolder(folderPicker.selectedFolder)
        onVisibleChanged: if (!visible && root.returnFocus) Qt.callLater(() => root.returnFocus?.forceActiveFocus())
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            MaterialIcon {
                text: Symbols.folder_open
                font.pixelSize: 22
                color: Caelestia.muted
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                UiText {
                    Layout.fillWidth: true
                    text: "Wallpaper folders"
                    font.pixelSize: 14
                    color: Caelestia.text
                    wrapMode: Text.WordWrap
                    Accessible.role: Accessible.Heading
                }
                UiText {
                    Layout.fillWidth: true
                    text: "Choose your folders. Changes are saved automatically."
                    font.pixelSize: 12
                    color: Caelestia.muted
                    wrapMode: Text.WordWrap
                }
            }
        }

        FolderSection {
            objectName: "wallpaperFolder"
            kind: "library"
            title: "Wallpaper library"
            description: "Images from this folder and its subfolders appear in the launcher."
            folder: root.libraryFolder ? FileStore.resolve(root.libraryFolder) : "No additional folder selected"
            custom: !!Desktop.wallpaperFolder
        }
        FolderSection {
            objectName: "wallhavenDownloadFolder"
            kind: "downloads"
            title: "Wallhaven downloads"
            description: "New downloads are saved here and included in your wallpaper library."
            folder: FileStore.resolve(Desktop.wallhavenDownloadFolder)
            custom: typeof Desktop.overrides.wallhavenDownloadFolder === "string" && !!Desktop.overrides.wallhavenDownloadFolder
        }
        UiText {
            objectName: "wallpaperFoldersMessage"
            Layout.fillWidth: true
            visible: text.length > 0
            text: root.message
            color: root.invalid || Desktop.warning ? Caelestia.error : Caelestia.muted
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }
    }

    component FolderSection: Rectangle {
        id: section
        required property string kind
        required property string title
        required property string description
        required property string folder
        required property bool custom
        Layout.fillWidth: true
        implicitHeight: details.implicitHeight + 24
        radius: 12
        color: Caelestia.surface

        ColumnLayout {
            id: details
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            UiText {
                Layout.fillWidth: true
                text: section.title
                font.pixelSize: 13
                color: Caelestia.text
                wrapMode: Text.WordWrap
            }
            UiText {
                Layout.fillWidth: true
                text: section.description
                font.pixelSize: 12
                color: Caelestia.muted
                wrapMode: Text.WordWrap
            }
            UiText {
                objectName: section.kind + "FolderPath"
                Layout.fillWidth: true
                text: section.folder
                textFormat: Text.PlainText
                font.family: Typography.mono
                font.pixelSize: 12
                wrapMode: Text.WrapAnywhere
                color: Caelestia.text
                Accessible.name: section.title + ": " + text
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                SettingsAction {
                    id: browseButton
                    objectName: "browse" + section.kind + "Folder"
                    Layout.fillWidth: true
                    implicitHeight: 36
                    text: "Browse…"
                    glyph: Symbols.folder_open
                    Accessible.name: "Browse for " + section.title.toLowerCase() + " folder"
                    onClicked: root.browse(section.kind, browseButton)
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(browseButton)
                }
                SettingsAction {
                    id: resetButton
                    objectName: "reset" + section.kind + "Folder"
                    implicitWidth: 36
                    implicitHeight: 36
                    iconOnly: true
                    text: "Use default " + section.title.toLowerCase() + " folder"
                    glyph: Symbols.refresh
                    enabled: section.custom
                    onClicked: root.saveFolder(section.kind, "")
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(resetButton)
                }
            }
        }
    }
}
