pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../../components"
import "../../services"
import "../../settings"
import "Actions.js" as Actions
import "Apps.js" as Apps

Item {
    id: root
    required property BarBase bar
    property bool wallpaperMode: false
    property bool positionOnOpen: false
    property var wallpaperChoices: ({ items: [], index: -1, previewPath: "" })
    property string requestedWallpaper: ""
    property string errorMessage: ""
    readonly property string query: field.text.trim()
    readonly property string tool: wallpaperMode ? "" : Desktop.launcherTool(query)
    readonly property string argument: tool ? query.slice(Desktop.prefixes[tool].length).trim() : ""
    readonly property bool commandMode: tool === "actions"
    readonly property bool appMode: !wallpaperMode && !tool
    readonly property var appIndex: Apps.catalog(installedApps.apps, Desktop.activePinnedApps,
        Desktop.hiddenApps, Desktop.appAliases, Desktop.launchCounts)
    readonly property var appMatches: appMode ? Apps.results(appIndex, query, Desktop.enabled("launcherFuzzy"), Desktop.resultLimit) : []
    readonly property bool schemeMode: tool === "actions" && /^(scheme|esquemas)(\s|$)/i.test(argument)
    readonly property var commands: schemeMode ? Caelestia.findSchemes(argument.replace(/^\S+\s*/, ""))
        : commandMode ? Actions.matching(argument, Desktop.actionAliases) : []
    readonly property var images: {
        if (!wallpaperMode) return []
        const filter = query.toLowerCase()
        return filter ? wallpaperChoices.items.filter(item => item.name.toLowerCase().includes(filter))
                      : wallpaperChoices.items
    }
    readonly property var activeList: wallpaperMode ? wallpaperResults : commandMode ? commandResults
        : appMode ? installedResults : appResults
    implicitWidth: 0
    implicitHeight: 0

    onImagesChanged: if (positionOnOpen) Qt.callLater(positionAtCurrentWallpaper)

    Connections {
        target: WallpaperCatalog
        enabled: root.positionOnOpen
        function onImagesChanged() { root.updateWallpaperChoices() }
        function onCurrentChanged() { root.updateWallpaperChoices() }
        function onScanningChanged() {
            if (root.positionOnOpen && !WallpaperCatalog.scanning) Qt.callLater(root.positionAtCurrentWallpaper)
        }
    }

    function toggle() {
        if (panel.visible && !panel.closing) { panel.close(); return }
        wallpaperMode = false
        errorMessage = ""
        field.text = ""
        panel.open()
        search.activate(panel.window)
        field.forceActiveFocus()
        refreshQuery()
    }
    function refreshQuery() {
        errorMessage = ""
        positionOnOpen = false
        if (!wallpaperMode && !commandMode && !appMode) {
            search.search(Desktop.prefixes[tool] + " " + argument)
        }
        activeList.currentIndex = 0
    }
    function moveSelection(step) {
        if (wallpaperMode) {
            wallpaperResults.navigate(step)
            return
        }
        const view = activeList
        if (!view.count) return
        const next = (view.currentIndex + step + view.count) % view.count
        view.currentIndex = next
        view.positionViewAtIndex(next, ListView.Contain)
    }
    function openWallpapers() {
        search.deactivate()
        wallpaperMode = true
        field.text = ""
        positionOnOpen = true
        updateWallpaperChoices()
        WallpaperCatalog.refresh()
        Qt.callLater(positionAtCurrentWallpaper)
        field.forceActiveFocus()
    }

    function updateWallpaperChoices() {
        // Keep the opening list in place while live changes update the catalog.
        requestedWallpaper = WallpaperCatalog.currentPathForScreen(bar.screenName)
        wallpaperChoices = WallpaperCatalog.choices(requestedWallpaper)
    }

    function positionAtCurrentWallpaper() {
        if (!positionOnOpen || !wallpaperMode || !panel.visible || !wallpaperResults.count) return
        const index = Math.max(0, wallpaperChoices.index)
        wallpaperResults.currentIndex = index
        wallpaperResults.positionViewAtIndex(index, PathView.Center)
        if (!WallpaperCatalog.scanning) positionOnOpen = false
    }

    function selectWallpaper(path: string): bool {
        if (!path) return false
        if (wallpaperMode && (path === wallpaperChoices.previewPath || path === requestedWallpaper)) return true
        if (!WallpaperCatalog.applyWallpaper(path)) {
            errorMessage = "Could not change the wallpaper. Try another image."
            return false
        }
        requestedWallpaper = path
        errorMessage = ""
        return true
    }

    function chooseWallpaper(path: string) {
        if (selectWallpaper(path)) panel.close()
    }
    function launchApp(id: string) {
        installedApps.launch(id)
        panel.close()
        Desktop.recordLaunch(id)
    }
    function dispatch(action) {
        if (!action) return
        if (schemeMode) {
            Caelestia.selectScheme(action.id)
            panel.close()
        } else if (action.id === "scheme") {
            const prefix = Desktop.prefixes.actions
            field.text = prefix + (/^[a-z]/.test(prefix) ? " " : "") + "scheme "
            field.cursorPosition = field.text.length
            field.forceActiveFocus()
            refreshQuery()
        } else if (action.id === "wallpapers") {
            openWallpapers()
        } else if (action.id === "random") {
            if (WallpaperCatalog.scanning || !WallpaperCatalog.images.length) {
                errorMessage = WallpaperCatalog.scanning ? "Looking for wallpapers…" : "No wallpapers available."
                return
            }
            chooseWallpaper(WallpaperCatalog.images[Math.floor(Math.random() * WallpaperCatalog.images.length)].path)
        } else if (action.tool) {
            field.text = Desktop.prefixes[action.tool] + " "
            field.cursorPosition = field.text.length
            field.forceActiveFocus()
            refreshQuery()
        } else {
            panel.close()
            const screenName = bar.screenName
            Qt.callLater(() => {
                if (action.page !== undefined) Desktop.openDashboard(screenName, action.page)
                else if (action.id === "settings") Desktop.openSettings(screenName)
                else if (action.id === "controls") Desktop.openControls(screenName)
            })
        }
    }
    function executeSelection() {
        const index = activeList.currentIndex
        if (index < 0 || index >= activeList.count) return
        if (wallpaperMode) chooseWallpaper(wallpaperResults.currentPath)
        else if (commandMode) dispatch(commands[index])
        else if (appMode) launchApp(appMatches[index].id)
    }
    function togglePin(appId: string) {
        const selectedId = appMatches[installedResults.currentIndex]?.id
        Desktop.togglePinnedApp(appId)
        Qt.callLater(() => {
            if (appMode) {
                installedResults.currentIndex = Math.max(0, appMatches.findIndex(app => app.id === selectedId))
                installedResults.positionViewAtIndex(installedResults.currentIndex, ListView.Contain)
            }
            if (panel.visible) field.forceActiveFocus()
        })
    }
    LaunchpadApps { id: installedApps }
    AppSearch {
        id: search
        onCloseRequested: panel.close()
        onQueryRequested: text => { field.text = text; root.refreshQuery() }
    }
    BarPopup {
        id: panel
        enter: PanelTransition { target: panel; entering: true }
        exit: PanelTransition { target: panel; entering: false }
        ownerBar: root.bar
        trackBar: false
        width: Math.min(root.wallpaperMode ? 1600 : Desktop.launcherWidth, root.Screen.width - 80)
        height: Math.min(root.wallpaperMode ? 330 : 540, root.Screen.height - 96)
        x: Math.round(root.Screen.virtualX + (root.Screen.width - width) / 2)
        y: Math.round(root.Screen.virtualY + root.Screen.height - Desktop.frameLine - height)
        title: "Quick Launch"
        anchor: root
        backdropItem: frame
        onVisibleChanged: if (!visible) {
            search.deactivate()
            root.positionOnOpen = false
        }
        EdgeDrawer {
            id: frame
            anchors.fill: parent
            ink: root.bar.theme.bar.background
            progress: panel.revealProgress
            fromBottom: true
            curve: root.bar.theme.popup.radius
            Rectangle {
                x: frame.curve + 2; y: 2
                width: parent.width - 2 * x; height: parent.height - y
                radius: frame.curve - 2
                color: root.bar.theme.popup.background
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width; height: 20
                    color: parent.color
                }
            }
            Item {
                id: launcherContent
                anchors.fill: parent
                anchors.leftMargin: frame.curve + 14; anchors.rightMargin: anchors.leftMargin
                anchors.topMargin: 14; anchors.bottomMargin: 12
                readonly property bool searchTop: Desktop.enabled("launcherSearchTop")

                ColumnLayout {
                    anchors.fill: parent
                    anchors.topMargin: launcherContent.searchTop ? searchBox.height + 10 : 0
                    anchors.bottomMargin: launcherContent.searchTop ? 0 : searchBox.height + 10
                    spacing: 10
                    StackLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        currentIndex: root.wallpaperMode ? 2 : root.commandMode ? 1 : root.appMode ? 3 : 0
                        ProviderResults {
                            id: appResults
                            onChosen: index => search.execute(index)
                            clip: true
                            model: search.results
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}
                            delegate: LauncherResult {
                                required property int index
                                required property var model
                                bar: root.bar
                                title: model.title
                                description: model.description
                                imageSource: model.icon
                                iconText: model.iconText || ""
                                glyph: root.tool === "calculator" ? Symbols.calculate
                                    : root.tool === "units" ? Symbols.straighten
                                    : root.tool === "windows" ? Symbols.desktop_windows : Symbols.search
                                selected: ListView.isCurrentItem && !model.separator
                                enabled: !model.separator
                                height: model.separator ? 28 : 56
                                onClicked: search.execute(index)
                            }
                            Connections {
                                target: search.results
                                function onModelReset() {
                                    appResults.currentIndex = 0
                                    Qt.callLater(function() {
                                        if (!root.commandMode && !root.wallpaperMode && !root.appMode && appResults.currentItem && !appResults.currentItem.enabled)
                                            appResults.moveSelection(1)
                                    })
                                }
                            }
                        }
                        ListView {
                            id: commandResults
                            clip: true
                            model: root.commands
                            delegate: LauncherResult {
                                required property var modelData
                                bar: root.bar
                                schemeItem: modelData.label ? modelData : null
                                title: schemeItem ? schemeItem.label : modelData.title
                                description: schemeItem ? schemeItem.description : modelData.description
                                glyph: schemeItem ? Symbols.palette : Symbols[modelData.symbol]
                                selected: ListView.isCurrentItem
                                onClicked: root.dispatch(modelData)
                            }
                        }
                        WallpaperCarousel {
                            id: wallpaperResults
                            bar: root.bar
                            images: root.images
                            onNavigationStarted: root.positionOnOpen = false
                            onBrowsed: path => {
                                if (root.wallpaperMode && panel.visible) root.selectWallpaper(path)
                            }
                            onChosen: path => root.chooseWallpaper(path)
                        }
                        ListView {
                            id: installedResults
                            clip: true
                            model: root.appMatches
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}
                            section.property: "group"
                            section.criteria: ViewSection.FullString
                            section.delegate: Item {
                                id: heading
                                required property string section
                                width: installedResults.width
                                height: 38
                                Accessible.role: Accessible.Heading
                                Accessible.name: section

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8

                                    MaterialIcon {
                                        text: heading.section === "Pinned" ? Symbols.push_pin : Symbols.apps
                                        font.pixelSize: 16
                                        color: heading.section === "Pinned" ? Caelestia.primary : Caelestia.muted
                                    }
                                    UiText {
                                        text: heading.section
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                        color: Caelestia.muted
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 1
                                        color: Caelestia.divider
                                    }
                                }
                            }
                            delegate: LauncherResult {
                                required property var modelData
                                bar: root.bar
                                title: modelData.name
                                description: Desktop.appAliases[modelData.id] || "Open app"
                                imageSource: (modelData.icon || "").replace(/\/\d+$/, "/" + installedApps.iconRevision)
                                selected: ListView.isCurrentItem
                                appId: modelData.id
                                onPinToggleRequested: root.togglePin(appId)
                                onClicked: root.launchApp(modelData.id)
                            }
                        }
                    }
                    Label {
                        font.family: Typography.sans
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.errorMessage || (root.wallpaperMode
                            ? WallpaperCatalog.scanning ? "Looking for wallpapers…" : !wallpaperResults.count ? "No wallpapers found. Choose a folder in Settings → Wallpaper & Style." : ""
                            : root.schemeMode && !commandResults.count ? "No matching colour schemes."
                            : root.commandMode && !commandResults.count ? "No matching actions. Type " + Desktop.prefixes.actions + " to list actions."
                            : root.appMode ? installedApps.loading ? "Loading apps…" : !installedResults.count ? "No matching apps." : ""
                            : !root.commandMode && !appResults.count ? search.loading ? "Searching…" : "No results" : "")
                        wrapMode: Text.Wrap
                        font.pixelSize: 12
                        color: root.bar.theme.colors.textSecondary
                    }
                }
                Rectangle {
                    id: searchBox
                    objectName: "launcherSearchBar"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: launcherContent.searchTop ? 0 : parent.height - height
                    height: 42
                    radius: 18
                    color: root.bar.theme.colors.card
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 8
                        spacing: 4
                        ToolButton {
                            Layout.preferredWidth: 24
                            text: root.wallpaperMode ? Symbols.arrow_back : Symbols.search
                            font.family: Typography.icon
                            font.variableAxes: Typography.iconAxes
                            font.pixelSize: 20
                            palette.buttonText: root.bar.theme.colors.text
                            Accessible.name: root.wallpaperMode ? "Back to search" : "Search"
                            background: Item {}
                            onClicked: {
                                if (root.wallpaperMode) search.activate(panel.window)
                                root.wallpaperMode = false
                                field.text = ""
                                root.refreshQuery()
                                field.forceActiveFocus()
                            }
                        }
                        TextField {
                            id: field
                            font.family: Typography.sans
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: root.bar.theme.colors.text
                            placeholderTextColor: root.bar.theme.colors.textSecondary
                            selectionColor: root.bar.theme.colors.accent
                            selectedTextColor: root.bar.theme.colors.textOnAccent
                            placeholderText: root.wallpaperMode ? "Filter wallpapers…" : "Search apps, " + Desktop.prefixes.actions
                                + " actions, " + Desktop.prefixes.windows + " windows, " + Desktop.prefixes.calculator + " calculate"
                            font.pixelSize: 14
                            selectByMouse: true
                            background: Item {}
                            onTextEdited: root.refreshQuery()
                            Keys.onPressed: event => {
                                if (root.activeList === appResults && appResults.handleKey(event.key)) {
                                    event.accepted = true
                                    return
                                }
                                if (event.key === Qt.Key_Down || event.key === Qt.Key_Up)
                                    root.moveSelection(event.key === Qt.Key_Down ? 1 : -1)
                                else if (root.wallpaperMode && !text.length && (event.key === Qt.Key_Left || event.key === Qt.Key_Right))
                                    root.moveSelection(event.key === Qt.Key_Right ? 1 : -1)
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.executeSelection()
                                else return
                                event.accepted = true
                            }
                        }
                        ToolButton {
                            Layout.preferredWidth: 24
                            text: Symbols.close
                            font.family: Typography.icon
                            font.variableAxes: Typography.iconAxes
                            font.pixelSize: 20
                            palette.buttonText: root.bar.theme.colors.text
                            Accessible.name: "Close Quick Launch"
                            background: Item {}
                            onClicked: panel.close()
                        }
                    }
                }
            }
        }
    }
}
