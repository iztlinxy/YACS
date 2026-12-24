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
    readonly property bool commandMode: !wallpaperMode && query.startsWith(">")
    readonly property bool homeMode: !wallpaperMode && query === ""
    readonly property var homeApps: Apps.ordered(installedApps.apps, Desktop.pinnedApps)
    readonly property var commands: commandMode ? Actions.matching(query.slice(1)) : []
    readonly property var images: wallpaperChoices.items.filter(item =>
        item.name.toLowerCase().includes(query.toLowerCase()))
    readonly property var activeList: wallpaperMode ? wallpaperResults : commandMode ? commandResults
        : homeMode ? installedResults : appResults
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
        if (panel.visible) { panel.close(); return }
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
        if (!wallpaperMode && !commandMode && !homeMode) {
            const text = /^[=@~]/.test(query) ? query[0] + " " + query.slice(1).trim() : query
            search.search(text)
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
        let next = view.currentIndex
        for (let attempt = 0; attempt < view.count; attempt++) {
            next = (next + step + view.count) % view.count
            const item = view.itemAtIndex(next)
            if (!item || item.enabled) break
        }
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
    function dispatch(action) {
        if (!action) return
        if (action.id === "wallpapers") {
            openWallpapers()
        } else if (action.id === "random") {
            if (WallpaperCatalog.scanning || !WallpaperCatalog.images.length) {
                errorMessage = WallpaperCatalog.scanning ? "Looking for wallpapers…" : "No wallpapers available."
                return
            }
            chooseWallpaper(WallpaperCatalog.images[Math.floor(Math.random() * WallpaperCatalog.images.length)].path)
        } else if (action.prefix) {
            field.text = action.prefix
            field.cursorPosition = field.text.length
            field.forceActiveFocus()
            refreshQuery()
        } else {
            panel.close()
            const screenName = bar.screenName
            Qt.callLater(() => {
                if (action.page !== undefined) Desktop.openDashboard(screenName, action.page)
                else if (action.id === "settings") Desktop.openSettings(screenName)
                else Desktop.openControls(screenName)
            })
        }
    }
    function executeSelection() {
        const index = activeList.currentIndex
        if (index < 0 || index >= activeList.count) return
        if (wallpaperMode) chooseWallpaper(wallpaperResults.currentPath)
        else if (commandMode) dispatch(commands[index])
        else if (homeMode) { installedApps.launch(homeApps[index].id); panel.close() }
        else search.execute(index)
    }
    function openAppMenu(appId: string, item: LauncherResult, x: real, y: real) {
        if (!appId) return
        appMenu.appId = appId
        appMenu.appTitle = item.title
        appMenu.appIcon = item.imageSource
        appMenu.popup(item, x, y)
    }
    function togglePin(appId: string) {
        const selectedId = homeApps[installedResults.currentIndex]?.id
        Desktop.togglePinnedApp(appId)
        Qt.callLater(() => {
            if (homeMode) {
                installedResults.currentIndex = Math.max(0, homeApps.findIndex(app => app.id === selectedId))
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
        ownerBar: root.bar
        trackBar: false
        width: Math.min(root.wallpaperMode ? 1600 : 600, root.Screen.width - 80)
        height: Math.min(root.wallpaperMode ? 330 : 540, root.Screen.height - 96)
        x: Math.round(root.Screen.virtualX + (root.Screen.width - width) / 2)
        y: Math.round(root.Screen.virtualY + root.Screen.height - Desktop.frameLine - height)
        title: "Quick Launch"
        anchor: root
        backdropItem: frame
        onVisibleChanged: if (!visible) {
            appMenu.close()
            search.deactivate()
            root.positionOnOpen = false
        }
        Canvas {
            id: frame
            anchors.fill: parent
            readonly property color ink: root.bar.theme.bar.background
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"), r = 22, w = width, h = height
                ctx.reset()
                ctx.fillStyle = ink
                ctx.beginPath()
                ctx.moveTo(0, h)
                ctx.quadraticCurveTo(r, h, r, h - r)
                ctx.lineTo(r, r)
                ctx.quadraticCurveTo(r, 0, 2 * r, 0)
                ctx.lineTo(w - 2 * r, 0)
                ctx.quadraticCurveTo(w - r, 0, w - r, r)
                ctx.lineTo(w - r, h - r)
                ctx.quadraticCurveTo(w - r, h, w, h)
                ctx.closePath()
                ctx.fill()
            }
            Rectangle {
                x: 24; y: 2
                width: parent.width - 48; height: parent.height - 2
                radius: 20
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
                anchors.leftMargin: 36; anchors.rightMargin: 36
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
                        currentIndex: root.wallpaperMode ? 2 : root.commandMode ? 1 : root.homeMode ? 3 : 0
                        ListView {
                            id: appResults
                            clip: true
                            model: search.results
                            spacing: 2
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}
                            delegate: LauncherResult {
                                id: searchResult
                                required property int index
                                required property var model
                                bar: root.bar
                                title: model.title
                                description: model.description
                                imageSource: model.icon
                                glyph: root.query.startsWith("=") ? Symbols.calculate
                                    : root.query.startsWith("~") ? Symbols.straighten
                                    : root.query.startsWith("@") ? Symbols.desktop_windows : Symbols.apps
                                selected: ListView.isCurrentItem && !model.separator
                                enabled: !model.separator
                                height: model.separator ? 28 : 56
                                appId: !model.separator && !/^[=@~]/.test(root.query)
                                    ? Apps.idForResult(installedApps.apps, model.title, model.path) : ""
                                onContextMenuRequested: (x, y) => root.openAppMenu(appId, searchResult, x, y)
                                onUnpinRequested: root.togglePin(appId)
                                onClicked: search.execute(index)
                            }
                            Connections {
                                target: search.results
                                function onModelReset() {
                                    appResults.currentIndex = 0
                                    Qt.callLater(function() {
                                        if (!root.commandMode && !root.wallpaperMode && !root.homeMode && appResults.currentItem && !appResults.currentItem.enabled)
                                            root.moveSelection(1)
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
                                title: modelData.title
                                description: modelData.description
                                glyph: Symbols[modelData.symbol]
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
                            model: root.homeApps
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
                                id: installedResult
                                required property var modelData
                                bar: root.bar
                                title: modelData.name
                                description: "Open app"
                                imageSource: (modelData.icon || "").replace(/\/\d+$/, "/" + installedApps.iconRevision)
                                selected: ListView.isCurrentItem
                                appId: modelData.id
                                onContextMenuRequested: (x, y) => root.openAppMenu(appId, installedResult, x, y)
                                onUnpinRequested: root.togglePin(appId)
                                onClicked: { installedApps.launch(modelData.id); panel.close() }
                            }
                        }
                    }
                    Label {
                        font.family: Typography.sans
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.errorMessage || (root.wallpaperMode
                            ? WallpaperCatalog.scanning ? "Looking for wallpapers…" : !wallpaperResults.count ? "No wallpapers found. Set YASB_WALLPAPERS_PATH in .env." : ""
                            : root.commandMode && !commandResults.count ? "No matching actions. Type > to see all actions."
                            : root.homeMode ? installedApps.loading ? "Loading apps…" : !installedResults.count ? "No installed apps found." : ""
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
                            placeholderText: root.wallpaperMode ? "Filter wallpapers…" : "Search apps, > actions, @ windows, or = calculate"
                            font.pixelSize: 14
                            selectByMouse: true
                            background: Item {}
                            onTextEdited: root.refreshQuery()
                            Keys.onPressed: event => {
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
                AppPinMenu {
                    id: appMenu
                    onToggleRequested: appId => root.togglePin(appId)
                    onClosed: if (panel.visible) field.forceActiveFocus()
                }
            }
        }
    }
}
