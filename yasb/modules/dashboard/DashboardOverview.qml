pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import "performance"
import QtQuick.Templates as T
import Yasb
import Yasb.Bar

Item {
    id: root
    required property BarBase bar
    required property WeatherForecast weather
    property int page: 0
    property date now: new Date()

    Timer {
        // The clock displays minutes. Align to the next boundary after each wake.
        interval: 60000 - (root.now.getSeconds() * 1000 + root.now.getMilliseconds())
        running: root.visible && root.page === 0
        onRunningChanged: if (running) root.now = new Date()
        repeat: true
        onTriggered: root.now = new Date()
    }

    Row {
        Repeater {
            id: tabs
            model: [
                { name: "Dashboard", glyph: Symbols.dashboard },
                { name: "Media", glyph: Symbols.library_music },
                { name: "Performance", glyph: Symbols.speed },
                { name: "Weather", glyph: Symbols.cloud }
            ]
            delegate: T.Button {
                id: tab
                required property var modelData
                required property int index
                readonly property real labelWidth: label.implicitWidth
                width: root.width / tabs.count
                height: 60
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.name
                Accessible.selected: root.page === index
                onClicked: root.page = index
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                background: Rectangle {
                    height: 55
                    radius: 12
                    Behavior on color { ColorAnimation { duration: Desktop.feedbackMs } }
                    color: tab.hovered || tab.visualFocus ? Caelestia.highest : "transparent"
                }
                contentItem: Column {
                    topPadding: 8
                    spacing: 3
                    Behavior on opacity { NumberAnimation { duration: Desktop.feedbackMs } }
                    opacity: root.page === tab.index ? 1 : 0.72
                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.glyph
                        font.pixelSize: 20
                        color: root.page === tab.index ? Caelestia.primary : Caelestia.muted
                    }
                    UiText {
                        id: label
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.name
                        font.pixelSize: 15
                        color: root.page === tab.index ? Caelestia.primary : Caelestia.muted
                    }
                }
            }
        }
    }
    Rectangle { y: 59; width: parent.width; height: 1; color: Caelestia.divider }
    Rectangle {
        readonly property real tabWidth: root.width / Math.max(1, tabs.count)
        readonly property var selectedTab: tabs.count ? tabs.itemAt(root.page) : null
        x: (root.page + 0.5) * tabWidth - targetWidth / 2
        readonly property real targetWidth: Math.min(tabWidth, (selectedTab?.labelWidth ?? 64) + 16)
        y: 57
        width: targetWidth
        height: 3
        topLeftRadius: 3
        topRightRadius: 3
        Behavior on width { NumberAnimation { duration: Desktop.selectionMs; easing.type: Easing.OutQuart } }
        color: Caelestia.primary
        Behavior on x { NumberAnimation { duration: Desktop.selectionMs; easing.type: Easing.OutQuart } }
    }

    NumberAnimation {
        id: pageFade
        target: body
        property: "opacity"
        from: 0.65
        to: 1
        duration: Desktop.feedbackMs
        easing.type: Easing.OutCubic
    }
    onPageChanged: if (!Desktop.reducedMotion) pageFade.restart()

    Item {
        id: body
        anchors.fill: parent

        Item {
            y: 74
            width: 768; height: 410
            visible: root.page === 0
            DashboardProfile { x: 262 }
            DashboardClock { y: 132; now: root.now }
            DashboardCalendar { x: 112; y: 132; today: root.now }
        }

        DashboardWeather {
            y: 74
            weather: root.weather
            visible: root.page === 0 || expanded
            expanded: root.page === 3
            onRequested: root.page = 3
        }
        DashboardPerformance {
            x: expanded ? 0 : 470
            y: expanded ? 74 : 206
            visible: root.page === 0 || expanded
            expanded: root.page === 2
            onRequested: root.page = 2
        }
        DashboardMedia {
            bar: root.bar
            x: expanded ? 0 : 586
            y: 74
            visible: root.page === 0 || expanded
            expanded: root.page === 1
        }
    }
}
