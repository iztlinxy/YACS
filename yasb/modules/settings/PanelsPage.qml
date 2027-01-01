pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"

Column {
    id: root
    spacing: 12
    signal launcherRequested()
    signal revealRequested(Item item)
    property var screens: Application.screens
    readonly property string targetScreen: Desktop.resolveNoticeScreen(screens)
    readonly property bool missingScreen: !!Desktop.noticeScreen && Desktop.noticeScreen !== targetScreen

    readonly property var panels: [
        { key: "motion", title: "Motion", glyph: Symbols.speed,
            description: "Panel transitions and selection feedback", options: ["reduceMotion"] },
        { key: "dashboard", title: "Dashboard", glyph: Symbols.dashboard,
            description: "Top panel and media", options: ["dashboardHover", "visualizer"] },
        { key: "launcher", title: "Launcher", glyph: Symbols.apps,
            description: "Search bar, results and pinned apps", options: ["launcherSearchTop", "launcherIcons", "launcherDescriptions", "launcherPinning"] },
        { key: "sidebar", title: "Sidebar", glyph: Symbols.desktop_windows,
            description: "Clock and status widgets", options: Desktop.options.filter(option => option.group === "bar").map(option => option.key) },
        { key: "desktop", title: "Desktop", glyph: Symbols.desktop_windows,
            description: "Clock and visualiser over the wallpaper", options: ["desktopClock", "desktopVisualizer"] },
        { key: "noticeScreen", title: "Notification display", glyph: Symbols.notifications,
            description: missingScreen ? Desktop.noticeScreen + " disconnected · Using primary display"
                : Desktop.noticeScreen || "Follow the primary display", options: [] },
        { key: "indicators", title: "Level indicators", glyph: Symbols.volume_up,
            description: "Notifications, actions and level feedback", options: ["osd", "micOsd", "eventBanners"] }
    ]

    UiText {
        width: parent.width
        text: "Expand a panel to configure it. Changes apply immediately and are saved automatically."
        wrapMode: Text.WordWrap
        font.pixelSize: 14
        color: Caelestia.muted
    }

    Repeater {
        model: root.panels

        delegate: SettingsSurface {
            id: panel
            required property var modelData
            width: root.width
            height: content.implicitHeight

            Column {
                id: content
                width: parent.width
                bottomPadding: header.checked ? 8 : 0

                SettingsButton {
                    id: header
                    objectName: panel.modelData.key + "Panel"
                    width: parent.width
                    text: panel.modelData.title
                    description: panel.modelData.description
                    glyph: panel.modelData.glyph
                    trailingGlyph: checked ? Symbols.expand_less : Symbols.expand_more
                    checkable: true
                    Accessible.expanded: checked
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(header)
                }

                Column {
                    width: parent.width
                    visible: header.checked

                    SettingsButton {
                        id: manageLauncher
                        visible: panel.modelData.key === "launcher"
                        width: panel.width
                        text: "Launcher settings"
                        description: "Search, prefixes, aliases and hidden apps"
                        glyph: Symbols.tune
                        onClicked: root.launcherRequested()
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(manageLauncher)
                    }
                    Repeater {
                        model: panel.modelData.key === "noticeScreen" ? 1 + root.screens.length : 0
                        delegate: SettingsButton {
                            id: displayChoice
                            required property int index
                            readonly property var monitor: index ? root.screens[index - 1] : null
                            readonly property string name: monitor?.name ?? ""
                            objectName: "noticeDisplay" + index
                            width: panel.width
                            text: index ? "Display " + index + " · " + name : "Follow primary display"
                            description: index ? monitor?.width + " × " + monitor?.height
                                + (index === 1 ? " · Primary" : "") : "Use the Windows primary display"
                            glyph: Symbols.desktop_windows
                            checked: Desktop.noticeScreen === name
                            trailingGlyph: checked ? Symbols.check : ""
                            Accessible.role: Accessible.RadioButton
                            Accessible.checked: checked
                            onClicked: Desktop.setNoticeScreen(name)
                            onActiveFocusChanged: if (activeFocus) root.revealRequested(displayChoice)
                        }
                    }

                    Repeater {
                        model: panel.modelData.options

                        delegate: SettingRow {
                            id: optionRow
                            required property string modelData
                            objectName: modelData
                            width: panel.width
                            text: Desktop.options.find(option => option.key === modelData)?.label ?? modelData
                            selected: Desktop.enabled(modelData)
                            grouped: true
                            onClicked: Desktop.toggle(modelData)
                            onActiveFocusChanged: if (activeFocus) root.revealRequested(optionRow)
                        }
                    }
                    Repeater {
                        model: panel.modelData.key === "indicators" ? 1 : 0
                        delegate: SettingsButton {
                            id: testButton
                            objectName: "noticeTestWindow"
                            width: panel.width
                            text: Desktop.noticeTestWindow.running ? "Stop listening for test notices" : "Listen for test notices"
                            description: "Accept requests from Show-TestNotification.ps1 for five minutes"
                            glyph: Symbols.notifications
                            enabled: Desktop.enabled("eventBanners") || Desktop.noticeTestWindow.running
                            onClicked: Desktop.noticeTestWindow.running = !Desktop.noticeTestWindow.running
                            onActiveFocusChanged: if (activeFocus) root.revealRequested(testButton)
                        }
                    }
                }
            }
        }
    }
}
