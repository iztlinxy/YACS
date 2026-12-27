pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import Yasb.Themes
import "../../components"
import "../../services" as Services
import "../../settings"

Window {
    id: root
    required property Item owner
    required property Theme theme
    required property AudioOutput output
    required property AudioInput input

    readonly property var sections: [
        { page: appearancePage, title: "Wallpaper & Style", glyph: Symbols.palette, description: "Wallpapers, fonts, theme" },
        { page: networkPage, title: "Network", glyph: Symbols.wifi, description: "Wi-Fi and Ethernet" },
        { page: devicesPage, title: "Connected devices", glyph: Symbols.devices, description: "Bluetooth, pairing" },
        { page: audioPage, title: "Audio", glyph: Symbols.volume_up, description: "App volumes, sound devices" },
        { page: updatesPage, title: "Updates", glyph: Symbols.system_update_alt, description: "YACS releases and downloads" },
        { page: panelsPage, title: "Panels", glyph: Symbols.desktop_windows, description: "Dashboard, launcher, sidebar, desktop and indicators" },
        { title: "Apps", glyph: Symbols.apps, description: "Default apps, favourites, hidden apps" },
        { title: "Services", glyph: Symbols.settings_suggest, description: "Poll intervals, lyrics backend" },
        { page: regionPage, title: "Language & region", glyph: Symbols.language, description: "Regional formats and weather units" },
        { page: aboutPage, title: "About", glyph: Symbols.info, description: "YACS version and project credits" }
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
    width: Math.max(1, Math.min(1080, owner.Screen.width - 48))
    height: Math.max(1, Math.min(660, owner.Screen.height - 72))
    x: owner.Screen.virtualX + Math.round((owner.Screen.width - width) / 2)
    y: owner.Screen.virtualY + Math.round((owner.Screen.height - height) / 2)

    WindowList { id: windows }
    function takeFocus() {
        windows.takeFocus(root)
        navigation.itemAt(sectionIndex)?.forceActiveFocus()
    }

    onSectionIndexChanged: if (page) page.contentY = 0
    Shortcut {
        sequence: "Esc"
        enabled: !(sectionLoader.item as WallpaperPage)?.dialogVisible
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
        id: panelsPage
        PanelsPage {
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
                        spacing: 5

                        Repeater {
                            id: navigation
                            model: root.sections
                            delegate: T.Button {
                                id: category
                                required property int index
                                required property var modelData
                                readonly property bool selected: root.sectionIndex === index

                                width: categories.width
                                height: 62
                                hoverEnabled: true
                                focusPolicy: Qt.StrongFocus
                                text: modelData.title
                                Accessible.name: modelData.title
                                Accessible.description: modelData.description
                                Accessible.selected: selected
                                ToolTip.visible: root.compact && hovered
                                ToolTip.text: text
                                ToolTip.delay: 500
                                onClicked: root.sectionIndex = index
                                onActiveFocusChanged: if (activeFocus) sidebar.reveal(category)

                                background: Rectangle {
                                    radius: 20
                                    color: category.selected ? Caelestia.primaryContainer
                                        : category.hovered ? Caelestia.card : "transparent"
                                    border.width: category.visualFocus ? 2 : 0
                                    border.color: Caelestia.primary
                                }

                                contentItem: RowLayout {
                                    spacing: 12

                                    Rectangle {
                                        Layout.preferredWidth: 36
                                        Layout.preferredHeight: 36
                                        radius: width / 2
                                        color: category.selected ? Caelestia.primary : "transparent"

                                        MaterialIcon {
                                            anchors.centerIn: parent
                                            text: category.modelData.glyph
                                            font.pixelSize: 18
                                            color: category.selected ? Caelestia.primaryInk : Caelestia.muted
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.rightMargin: 10
                                        visible: !root.compact
                                        spacing: 1

                                        UiText {
                                            Layout.fillWidth: true
                                            text: category.text
                                            font.pixelSize: 16
                                            font.weight: Font.DemiBold
                                            color: Caelestia.text
                                            elide: Text.ElideRight
                                        }
                                        UiText {
                                            Layout.fillWidth: true
                                            text: category.modelData.description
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

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46

                    UiText {
                        Layout.fillWidth: true
                        text: root.section.title
                        font.pixelSize: root.compact ? 23 : 28
                        font.weight: Font.DemiBold
                        color: Caelestia.text
                        elide: Text.ElideRight
                        Accessible.role: Accessible.Heading
                        Accessible.name: text
                    }
                    ActionTile {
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
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: options.implicitHeight

                    Column {
                        id: options
                        width: Math.max(1, page.width - 8)
                        spacing: 5

                        Loader {
                            id: sectionLoader
                            width: options.width
                            active: root.visible && !!root.section.page
                            visible: active
                            sourceComponent: root.section.page ?? null
                        }
                        UiText {
                            width: options.width
                            height: page.height
                            visible: !root.section.page
                            text: "Page under construction"
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            wrapMode: Text.WordWrap
                            font.pixelSize: 16
                            color: Caelestia.muted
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
