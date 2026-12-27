pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../settings"
import Yasb.Bar
import "../../components"
import "../../modules/dashboard" as Local

Item {
    id: root
    required property BarBase bar
    property int hoverDelay: Desktop.hoverDelay
    property int closeDelay: Desktop.closeDelay
    implicitWidth: Math.min(300, bar.width * 0.35)
    implicitHeight: Desktop.frameLine
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Open Dashboard"
    Accessible.onPressAction: showPanel()
    Keys.onReturnPressed: showPanel()
    Keys.onSpacePressed: showPanel()

    WeatherForecast {
        id: forecast
        locationId: "weather"
        units: Desktop.weatherUnits
        timeFormat: Desktop.enabled("clock24") ? "24h" : "12h"
        hideDecimal: true
        forecastDays: 7
    }

    Hotkey {
        keys: Desktop.dashboardKey
        screen: "active"
        onActivated: panel.visible ? panel.close() : root.showPanel()
    }
    Connections {
        target: Desktop
        function onOpenDashboard(screenName: string, page: int) {
            if (screenName === root.bar.screenName) root.showPanel(page)
        }
    }

    function showPanel(page = 0) {
        if (!root.Window.window?.visible) return
        dashboardHover.cancel()
        const screen = root.Screen
        const origin = trigger.mapToGlobal(0, trigger.height)
        // The 800 px body has a 24 px curve connecting each side to the frame.
        const factor = Math.min(1, (screen.width - 64) / 848, (screen.height - 56) / 514)
        panel.width = Math.floor(848 * factor)
        panel.height = Math.floor(514 * factor)
        panel.x = Math.round(screen.virtualX + (screen.width - panel.width) / 2)
        // The popup starts below the detection area, so it cannot steal its hover.
        panel.y = Math.ceil(origin.y)
        if (!panel.visible) panel.open()
        const overview = cards.item as Local.DashboardOverview
        if (overview) overview.page = page
    }

    MouseArea {
        id: trigger
        anchors.top: parent.top
        width: parent.width
        // Stay within the visible 8 px frame and leave the popup its own boundary.
        height: Desktop.frameLine - 1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.showPanel()
    }
    PopupHover {
        id: dashboardHover
        popup: panel
        enabled: Desktop.enabled("dashboardHover") && (root.Window.window?.visible ?? false)
        triggerHovered: trigger.containsMouse
        panelHovered: panelHover.hovered
        openDelay: root.hoverDelay
        closeDelay: root.closeDelay
        onOpenRequested: root.showPanel()
    }
    BarPopup {
        id: panel
        ownerBar: root.bar
        title: "Dashboard"
        anchor: trigger
        backdropItem: surface
        pinned: true
        width: 848
        height: 514

        Canvas {
            id: surface
            anchors.fill: parent
            readonly property color ink: root.bar.theme.bar.background
            onInkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"), r = 24 * width / 848, w = width, h = height
                ctx.reset()
                ctx.fillStyle = ink
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.quadraticCurveTo(r, 0, r, r)
                ctx.lineTo(r, h - r)
                ctx.quadraticCurveTo(r, h, 2 * r, h)
                ctx.lineTo(w - 2 * r, h)
                ctx.quadraticCurveTo(w - r, h, w - r, h - r)
                ctx.lineTo(w - r, r)
                ctx.quadraticCurveTo(w - r, 0, w, 0)
                ctx.closePath()
                ctx.fill()
            }
            HoverHandler { id: panelHover }
            // Keep all six cards in proportion, including on small displays.
            Loader {
                id: cards
                anchors.centerIn: parent
                width: 768
                height: 484
                scale: Math.min(panel.width / 848, panel.height / 514)
                active: panel.visible
                sourceComponent: Local.DashboardOverview {
                    bar: root.bar
                    weather: forecast
                }
            }
        }
    }
}
