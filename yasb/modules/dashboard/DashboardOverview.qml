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
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Row {
        Repeater {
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
                width: 192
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
                    color: tab.hovered || tab.visualFocus ? Caelestia.highest : "transparent"
                }
                contentItem: Column {
                    topPadding: 8
                    spacing: 3
                    opacity: root.page === tab.index ? 1 : 0.72
                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tab.modelData.glyph
                        font.pixelSize: 20
                        color: root.page === tab.index ? Caelestia.primary : Caelestia.muted
                    }
                    UiText {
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
        x: root.page * 192 + 57
        y: 57
        width: 78; height: 3; radius: 2
        color: Caelestia.primary
        Behavior on x { NumberAnimation { duration: 145; easing.type: Easing.OutCubic } }
    }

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
