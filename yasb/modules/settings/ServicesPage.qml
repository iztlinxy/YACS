pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Dialogs
import Yasb
import "../../settings"

Column {
    id: root
    spacing: 12
    signal revealRequested(Item item)
    readonly property bool dialogVisible: picker.visible

    FolderDialog {
        id: picker
        parentWindow: root.Window.window
        title: "Choose lyrics folder"
        onAccepted: Desktop.save(Object.assign({}, Desktop.overrides, {
            lyricsFolder: FileStore.resolve(selectedFolder.toString())
        }))
    }
    SettingRow {
        width: parent.width
        text: "Lyrics in Dashboard → Media"
        selected: Desktop.enabled("lyrics")
        onClicked: Desktop.toggle("lyrics")
        onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
    }
    SettingRow {
        width: parent.width
        text: "Automatic lyrics · LRCLIB"
        description: "When Lyrics is open and no local file exists, send the song title and artist to LRCLIB."
        enabled: Desktop.enabled("lyrics")
        selected: Desktop.enabled("onlineLyrics")
        onClicked: Desktop.toggle("onlineLyrics")
        onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
    }
    SettingsButton {
        width: parent.width
        glyph: Symbols.folder_open
        text: "Lyrics folder"
        description: Desktop.lyricsFolder
        onClicked: picker.open()
        onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
    }
    UiText {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Caelestia.muted
        text: "Use Artist - Title.lrc for synced lyrics or Artist - Title.txt for plain text. Files stay on this device."
    }
    SettingRow {
        width: parent.width
        text: "Clipboard history in Launcher"
        selected: Desktop.enabled("clipboardHistory")
        onClicked: Desktop.toggle("clipboardHistory")
        onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
    }
    UiText {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Caelestia.muted
        objectName: "clipboardHint"
        text: "Enable Windows clipboard history with Win + V. Type " + Desktop.prefixes.clipboard
            + " followed by a space in Launcher to browse up to 30 items. Previews may show sensitive text. Turning this off leaves Windows history intact."
    }
}
