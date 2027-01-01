pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Bar
import "../../settings"
import "../../components"
import "../settings" as Settings

Item {
    id: root
    required property BarBase bar
    property bool hoverOpened: false
    property Settings.SettingsWindow settingsWindow: null
    property int lastSection: 0
    width: bar.width
    height: bar.height

    function showControls(fromHover: bool) {
        if (!root.Window.window?.visible || settingsWindow) return
        panelHover.cancel()
        hoverOpened = fromHover
        panel.showPanel()
    }

    Item {
        id: panelAnchor
        y: Math.round(root.height / 2)
        onYChanged: if (panel?.visible) panel.placePanel()
    }

    MouseArea {
        id: trigger
        x: 1
        width: Math.max(0, root.width - x)
        height: root.height
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
    PopupHover {
        id: panelHover
        popup: panel
        enabled: !!root.Window.window?.visible && !root.settingsWindow
        triggerHovered: trigger.containsMouse
        panelHovered: panel.hovered
        closeOnLeave: root.hoverOpened
        onOpenRequested: root.showControls(true)
    }
    Hotkey {
        keys: Desktop.controlsKey
        screen: "active"
        onActivated: {
            if (panel.visible && !panel.closing) panel.close()
            else Desktop.openControls(root.bar.screenName)
        }
    }
    Connections {
        target: Desktop
        function onOpenControls(screenName: string) {
            if (screenName !== root.bar.screenName) return
            root.settingsWindow?.close()
            root.showControls(false)
        }
        function onOpenSettings(screenName: string) {
            if (screenName !== root.bar.screenName) {
                root.settingsWindow?.close()
            } else if (root.Window.window?.visible) {
                panelHover.cancel()
                if (panel.visible) panel.close()
                if (!root.settingsWindow)
                    root.settingsWindow = settingsComponent.createObject(root, {sectionIndex: root.lastSection}) as Settings.SettingsWindow
                root.settingsWindow?.show()
                root.settingsWindow?.takeFocus()
            }
        }
        function onToggleSettings(screenName: string) {
            if (screenName !== root.bar.screenName) return
            if (root.settingsWindow) root.settingsWindow.close()
            else Desktop.openSettings(screenName)
        }
        function onOpenSettingsPage(screenName: string, pageTitle: string) {
            if (screenName !== root.bar.screenName) return
            Desktop.openSettings(screenName)
            const window = root.settingsWindow
            if (!window) return
            const index = window.sections.findIndex(section => section.title === pageTitle)
            if (index >= 0) window.sectionIndex = index
            window.takeFocus()
        }
    }
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible) root.settingsWindow?.close()
        }
    }
    Component {
        id: settingsComponent
        Settings.SettingsWindow {
            id: settings
            owner: root
            theme: root.bar.theme
            output: outputService
            input: inputService
            onClosing: {
                root.lastSection = settings.sectionIndex
                root.settingsWindow = null
                settings.destroy()
            }
        }
    }
    SidePanel {
        id: panel
        anchor: panelAnchor
        ownerBar: root.bar
        enter: PanelTransition { target: panel; entering: true }
        exit: PanelTransition { target: panel; entering: false }
        spanFrame: true
        pinned: root.hoverOpened
        onVisibleChanged: if (!visible) root.hoverOpened = false
        title: "Control Center"
        width: Math.min(388, root.Screen.width - root.bar.width)
        height: Math.max(0, root.Screen.height - 2 * Desktop.frameLine + 2)
        Loader {
            id: panelContent
            parent: panel.backdropItem
            x: panel.dockInset + 12
            y: 12
            width: Math.max(0, panel.width - x - 12)
            height: Math.max(0, panel.height - 24)
            active: panel.visible
            sourceComponent: ControlsPanel {
                output: outputService
                input: inputService
                onDismissed: panel.close()
                onSettingsRequested: Desktop.openSettings(root.bar.screenName)
            }
        }
    }

    // Do not announce the first device enumeration as a user change.
    Timer { id: startup; interval: 1400; running: true }
    LevelOsd {
        id: osd
        trigger: root
        suppressed: startup.running || panel.visible || !!root.settingsWindow
    }
    AudioOutput {
        id: outputService
        onVolumeChanged: if (available) osd.announce("Volume", muted ? Symbols.volume_off : Symbols.volume_up, volume, muted)
    }
    AudioInput {
        id: inputService
        onVolumeChanged: if (available && Desktop.enabled("micOsd"))
            osd.announce("Microphone", muted ? Symbols.mic_off : Symbols.mic, volume, muted)
    }
    DisplayBrightness {
        id: brightnessService
        window: root.Window.window
        pollInterval: 5
        property int previousLevel: -1
        onChanged: {
            if (available && previousLevel >= 0 && brightness !== previousLevel)
                osd.announce("Brightness", Symbols.brightness_high, brightness, false)
            previousLevel = available ? brightness : -1
        }
    }
}
