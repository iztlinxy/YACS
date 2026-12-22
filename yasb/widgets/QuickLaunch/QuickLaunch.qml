pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../settings"
import "../../modules/launcher" as Launcher
import "../../components" as Local
import "../../modules/shortcuts" as Shortcuts

Local.BarItem {
    id: root
    property Shortcuts.ShortcutsWindow shortcutsWindow: null
    implicitHeight: 28
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Open Quick Launch"
    function toggleLauncher() {
        launcher.active = true
        const popup = launcher.item as Launcher.BottomLauncher
        if (popup) popup.toggle()
    }
    Accessible.onPressAction: toggleLauncher()
    Keys.onReturnPressed: toggleLauncher()
    Keys.onSpacePressed: toggleLauncher()
    function toggleShortcuts() {
        if (!root.Window.window?.visible) return
        if (root.shortcutsWindow) {
            root.shortcutsWindow.close()
            return
        }
        root.shortcutsWindow = shortcutsComponent.createObject(root, {owner: root}) as Shortcuts.ShortcutsWindow
        root.shortcutsWindow?.show()
        root.shortcutsWindow?.takeFocus()
    }
    Component {
        id: shortcutsComponent
        Shortcuts.ShortcutsWindow {
            id: window
            onClosing: {
                root.shortcutsWindow = null
                window.destroy()
            }
        }
    }
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible) root.shortcutsWindow?.close()
        }
    }
    Hotkey {
        keys: root.bar.edge === "left" ? Desktop.shortcutsKey : ""
        screen: "active"
        onActivated: root.toggleShortcuts()
    }
    Hotkey {
        keys: root.bar.edge === "left" ? Desktop.launcherKey : ""
        screen: "active"
        onActivated: root.toggleLauncher()
    }
    Hotkey {
        keys: root.bar.edge === "left" ? Desktop.settingsKey : ""
        screen: "active"
        onActivated: Desktop.toggleSettings(root.bar.screenName)
    }
    Loader {
        id: launcher
        active: false
        sourceComponent: Launcher.BottomLauncher { bar: root.bar }
    }
    MaterialIcon {
        anchors.centerIn: parent
        text: Symbols.apps
        font.pixelSize: 22
        color: root.bar.vertical ? root.bar.theme.colors.accent : root.bar.theme.colors.textSecondary
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleLauncher()
    }
}
