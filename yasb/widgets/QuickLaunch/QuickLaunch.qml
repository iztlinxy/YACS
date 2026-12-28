pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../settings"
import "../../modules/launcher" as Launcher
import "../../components" as Local

Local.BarItem {
    id: root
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
    Hotkey {
        keys: root.bar.edge === "left" ? Desktop.shortcutsKey : ""
        screen: "active"
        onActivated: {
            if (root.Window.window?.visible) Desktop.openSettingsPage(root.bar.screenName, "Shortcuts")
        }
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
