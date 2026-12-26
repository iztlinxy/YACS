pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"

Column {
    id: root
    spacing: 12
    signal revealRequested(Item item)

    readonly property var panels: [
        { key: "dashboard", title: "Dashboard", glyph: Symbols.dashboard,
            description: "Top panel and media", options: ["dashboardHover", "visualizer"] },
        { key: "launcher", title: "Launcher", glyph: Symbols.apps,
            description: "Search bar, results and pinned apps", options: ["launcherSearchTop", "launcherIcons", "launcherDescriptions", "launcherPinning"] },
        { key: "sidebar", title: "Sidebar", glyph: Symbols.desktop_windows,
            description: "Clock and status widgets", options: Desktop.options.filter(option => option.group === "bar").map(option => option.key) },
        { key: "desktop", title: "Desktop", glyph: Symbols.desktop_windows,
            description: "Clock and visualiser over the wallpaper", options: ["desktopClock", "desktopVisualizer"] },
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

        delegate: Rectangle {
            id: panel
            required property var modelData
            width: root.width
            height: content.implicitHeight
            radius: 16
            color: Caelestia.card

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
                }
            }
        }
    }
}
