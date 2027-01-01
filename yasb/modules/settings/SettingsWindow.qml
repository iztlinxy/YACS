pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import Yasb.Themes
import "../../services" as Services
import "../../settings"

Window {
    id: root
    required property Item owner
    required property Theme theme
    required property AudioOutput output
    required property AudioInput input

    readonly property var sections: [
        { group: "Personalization", page: appearancePage, title: "Wallpaper & Style", glyph: Symbols.palette, description: "Wallpapers, fonts, theme" },
        { group: "Connectivity", page: networkPage, title: "Network", glyph: Symbols.wifi, description: "Wi-Fi and Ethernet" },
        { group: "Connectivity", page: devicesPage, title: "Connected devices", glyph: Symbols.devices, description: "Bluetooth, pairing" },
        { group: "Controls", page: audioPage, title: "Audio", glyph: Symbols.volume_up, description: "App volumes, sound devices" },
        { group: "Controls", page: panelsPage, title: "Panels", glyph: Symbols.desktop_windows, description: "Dashboard, launcher, sidebar, desktop and indicators" },
        { group: "Controls", page: shortcutsPage, title: "Shortcuts", glyph: Symbols.keyboard, description: "Keyboard shortcuts for YACS and GlazeWM" },
        { group: "YACS", page: launcherPage, title: "Launcher", glyph: Symbols.apps, description: "Search, prefixes, aliases and hidden apps" },
        { group: "YACS", page: servicesPage, title: "Services", glyph: Symbols.settings_suggest, description: "Lyrics and clipboard history" },
        { group: "YACS", page: regionPage, title: "Language & region", glyph: Symbols.language, description: "Language, weather, units and time formats" },
        { group: "System", page: updatesPage, title: "Updates", glyph: Symbols.system_update_alt, description: "YACS releases and downloads" },
        { group: "System", page: aboutPage, title: "About System", glyph: Symbols.info, description: "Specs, versions and project credits" }
    ]
    property int sectionIndex: 0
    readonly property var section: sections[sectionIndex]
    readonly property bool compact: width < 650
    readonly property bool translucent: Desktop.enabled("settingsTransparency")

    title: "IztliDots Settings"
    transientParent: null
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    screen: Application.screens.find(display => display.name === root.owner.Screen.name) ?? null
    width: Math.max(1, Math.round(owner.Screen.width * 0.6))
    height: Math.max(1, Math.round(owner.Screen.height * 0.6))
    x: owner.Screen.virtualX + Math.round((owner.Screen.width - width) / 2)
    y: owner.Screen.virtualY + Math.round((owner.Screen.height - height) / 2)

    WindowList { id: windows }
    function takeFocus() {
        windows.takeFocus(root)
        const shortcuts = sectionLoader.item as ShortcutsPage
        if (shortcuts) shortcuts.focusSearch()
        else navigation.itemAt(sectionIndex)?.forceActiveFocus()
    }

    onSectionIndexChanged: if (page) page.contentY = 0
    Shortcut {
        sequence: "Esc"
        enabled: !(sectionLoader.item as WallpaperPage)?.dialogVisible
            && !(sectionLoader.item as ServicesPage)?.dialogVisible
            && !(sectionLoader.item as NetworkPage)?.dialogVisible
        onActivated: {
            const appearance = sectionLoader.item as WallpaperPage
            if (!appearance?.goBack()) root.close()
        }
    }

    Component {
        id: appearancePage
        WallpaperPage {
            screenName: root.owner.Screen.name
            theme: root.theme
            viewportHeight: page.height
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: networkPage
        NetworkPage {
            active: root.visible
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: devicesPage
        ConnectedDevicesPage {
            active: root.visible
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: audioPage
        AudioPage {
            output: root.output
            input: root.input
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: servicesPage
        ServicesPage {
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: launcherPage
        LauncherPage {
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: panelsPage
        PanelsPage {
            onLauncherRequested: root.sectionIndex = root.sections.findIndex(entry => entry.title === "Launcher")
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: shortcutsPage
        ShortcutsPage {
            onRevealRequested: item => page.reveal(item)
        }
    }
    Component {
        id: updatesPage
        UpdatesPage {
            monitor: Services.YacsUpdates
            onRevealRequested: item => page.reveal(item)
        }
    }

    Component {
        id: regionPage
        LanguageRegionPage {
            screenName: root.owner.Screen.name
            onRevealRequested: item => page.reveal(item)
        }
    }

    Component {
        id: aboutPage
        AboutPage {
            version: Services.YacsUpdates.installedVersion
            onRevealRequested: item => page.reveal(item)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Caelestia.lowest, root.translucent ? 0.85 : 1)
        radius: 28
        border.color: Caelestia.divider
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.margins: root.compact ? 10 : 16
            spacing: root.compact ? 10 : 24

            ColumnLayout {
                Layout.minimumWidth: Layout.preferredWidth
                Layout.preferredWidth: root.compact ? 52 : Math.round(root.width * 0.33)
                Layout.maximumWidth: Layout.preferredWidth
                Layout.fillHeight: true
                spacing: 12

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    color: Caelestia.card
                    radius: height / 2

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10

                        MaterialIcon {
                            text: Symbols.search
                            font.pixelSize: 16
                            color: Caelestia.muted
                        }
                        UiText {
                            Layout.fillWidth: true
                            visible: !root.compact
                            text: "Search settings"
                            font.pixelSize: 15
                            color: Caelestia.muted
                        }
                    }
                }

                SettingsScroll {
                    id: sidebar
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: categories.implicitHeight

                    Column {
                        id: categories
                        width: Math.max(1, sidebar.width - 8)
                        spacing: 3

                        Repeater {
                            id: navigation
                            model: root.sections
                            delegate: Column {
                                id: entry
                                required property int index
                                required property var modelData
                                onActiveFocusChanged: if (activeFocus) category.forceActiveFocus()
                                readonly property bool firstInGroup: index === 0
                                    || root.sections[index - 1].group !== modelData.group
                                readonly property bool lastInGroup: index === root.sections.length - 1
                                    || root.sections[index + 1].group !== modelData.group
                                width: categories.width
                                spacing: 0

                                Item {
                                    width: parent.width
                                    height: entry.firstInGroup ? (entry.index === 0 ? 24 : 34) : 0
                                    visible: entry.firstInGroup

                                    UiText {
                                        anchors.left: parent.left
                                        anchors.leftMargin: root.compact ? 0 : 6
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: 7
                                        width: parent.width - (root.compact ? 0 : 12)
                                        text: root.compact ? entry.modelData.group.charAt(0) : entry.modelData.group
                                        font.pixelSize: root.compact ? 11 : 12
                                        color: Caelestia.muted
                                        elide: Text.ElideRight
                                        horizontalAlignment: root.compact ? Text.AlignHCenter : Text.AlignLeft
                                        Accessible.role: Accessible.Heading
                                        Accessible.name: entry.modelData.group
                                    }
                                }

                                T.Button {
                                    id: category
                                    readonly property bool selected: root.sectionIndex === entry.index
                                    width: parent.width
                                    height: root.compact ? 50 : 58
                                    hoverEnabled: true
                                    focusPolicy: Qt.StrongFocus
                                    text: entry.modelData.title
                                    Accessible.name: entry.modelData.title
                                    Accessible.description: entry.modelData.description
                                    Accessible.selected: selected
                                    ToolTip.visible: root.compact && hovered
                                    ToolTip.text: text
                                    ToolTip.delay: 500
                                    onClicked: root.sectionIndex = entry.index
                                    onActiveFocusChanged: if (activeFocus) sidebar.reveal(category)

                                    background: Rectangle {
                                        radius: category.selected ? 24 : 4
                                        topLeftRadius: category.selected ? 24 : entry.firstInGroup ? 22 : 4
                                        topRightRadius: topLeftRadius
                                        bottomLeftRadius: category.selected ? 24 : entry.lastInGroup ? 22 : 4
                                        bottomRightRadius: bottomLeftRadius
                                        color: category.selected ? Caelestia.primaryContainer
                                            : category.hovered ? Caelestia.highest
                                            : Qt.alpha(Caelestia.card, root.translucent ? 0.4 : 1)
                                        border.width: category.visualFocus ? 2 : 0
                                        border.color: Caelestia.primary
                                    }

                                    contentItem: RowLayout {
                                        spacing: 12

                                        Rectangle {
                                            Layout.preferredWidth: 36
                                            Layout.preferredHeight: 36
                                            radius: width / 2
                                            color: category.selected ? Caelestia.primary : Caelestia.high

                                            MaterialIcon {
                                                anchors.centerIn: parent
                                                text: entry.modelData.glyph
                                                font.pixelSize: 18
                                                color: category.selected ? Caelestia.primaryInk : Caelestia.muted
                                            }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.rightMargin: 10
                                            visible: !root.compact
                                            spacing: 4

                                            UiText {
                                                Layout.fillWidth: true
                                                text: category.text
                                                font.pixelSize: 14
                                                color: Caelestia.text
                                                elide: Text.ElideRight
                                            }
                                            UiText {
                                                Layout.fillWidth: true
                                                text: entry.modelData.description
                                                font.pixelSize: 12
                                                color: Caelestia.muted
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                    padding: 0
                                    leftPadding: root.compact ? 4 : 10
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46

                    UiText {
                        Layout.fillWidth: true
                        text: root.section.page === aboutPage ? "About" : root.section.title
                        font.pixelSize: root.compact ? 23 : 28
                        font.weight: Font.DemiBold
                        color: Caelestia.text
                        elide: Text.ElideRight
                        Accessible.role: Accessible.Heading
                        Accessible.name: text
                    }
                    SettingsAction {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        iconOnly: true
                        text: "Close settings"
                        glyph: Symbols.close
                        onClicked: root.close()
                    }
                }

                UiText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Desktop.warning
                    wrapMode: Text.WordWrap
                    color: Caelestia.error
                }

                SettingsScroll {
                    id: page
                    readonly property int horizontalPadding: root.compact ? 8 : Math.min(96, Math.round(width * 0.1))
                    readonly property int verticalPadding: 16
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: options.y + options.implicitHeight + verticalPadding

                    Column {
                        id: options
                        x: page.horizontalPadding
                        y: page.verticalPadding
                        width: Math.max(1, page.width - 2 * page.horizontalPadding - 8)
                        spacing: 5

                        Loader {
                            id: sectionLoader
                            width: options.width
                            active: root.visible && !!root.section.page
                            visible: active
                            sourceComponent: root.section.page ?? null
                            onLoaded: (item as ShortcutsPage)?.focusSearch()
                        }
                        SettingsCard {
                            width: options.width
                            visible: !root.section.page
                            UiText {
                                Layout.fillWidth: true
                                text: "Page under construction"
                                Accessible.role: Accessible.StaticText
                                Accessible.name: text
                                wrapMode: Text.WordWrap
                                font.pixelSize: 14
                                color: Caelestia.muted
                            }
                        }
                    }
                }
            }
        }
    }

    component SettingsScroll: Flickable {
        clip: true
        contentWidth: width
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        function reveal(item: Item) {
            const top = item.mapToItem(contentItem, 0, 0).y
            if (top < contentY) contentY = top
            else if (top + item.height > contentY + height)
                contentY = Math.min(top, top + item.height - height)
        }
    }
}
