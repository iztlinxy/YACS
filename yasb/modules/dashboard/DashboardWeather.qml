pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Controls.Basic
import Yasb

Item {
    id: root
    required property WeatherForecast weather
    required property bool expanded
    signal requested()
    width: expanded ? 768 : 251
    height: expanded ? 410 : 121
    readonly property var locale: Qt.locale(Desktop.localeName)
    readonly property bool picking: expanded && field.text.trim().length > 1
    onExpandedChanged: if (!expanded) field.clear()

    component SkyIcon: MaterialIcon {
        required property string condition
        color: Caelestia.tertiary
        text: condition === "sunnyDay" ? Symbols.clear_day : condition === "clearNight" ? Symbols.clear_night
            : condition.startsWith("thunder") ? Symbols.thunderstorm
            : condition.startsWith("snow") ? Symbols.weather_snowy
            : /^(rain|drizzle)/.test(condition) ? Symbols.rainy
            : condition.startsWith("fog") ? Symbols.foggy
            : condition.startsWith("partly") ? Symbols.partly_cloudy_day : Symbols.cloud
    }

    Rectangle {
        visible: !root.picking
        y: root.expanded ? 64 : 0
        width: root.width; height: root.expanded ? 196 : 121
        radius: 38
        color: hover.hovered ? Caelestia.highest : Caelestia.card
        HoverHandler {
            id: hover
            enabled: !root.expanded
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler { enabled: !root.expanded; onTapped: root.requested() }
        Accessible.role: Accessible.Button
        Accessible.name: "Weather. " + temperature.text + " " + conditionText.text
        Accessible.onPressAction: root.requested()
        SkyIcon {
            x: root.expanded ? 60 : 46
            anchors.verticalCenter: parent.verticalCenter
            condition: root.weather.ready ? root.weather.condition : "sunnyDay"
            font.pixelSize: root.expanded ? 96 : 64
        }
        Column {
            x: root.expanded ? 196 : 119
            width: root.expanded ? 510 : 115
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            UiText {
                width: parent.width
                visible: root.expanded && root.weather.hasLocation
                text: root.weather.location.name || ""
                color: Caelestia.muted; font.pixelSize: 19
                elide: Text.ElideRight
            }
            UiText {
                id: temperature
                width: parent.width
                text: root.weather.ready ? root.weather.values.temp : Desktop.weatherUnits === "imperial" ? "—°F" : "—°C"
                color: Caelestia.text
                font.pixelSize: root.expanded ? 46 : 35
                font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 24
                horizontalAlignment: root.expanded ? Text.AlignLeft : Text.AlignHCenter
            }
            UiText {
                id: conditionText
                width: parent.width
                text: !root.weather.hasLocation ? "Choose a city" : root.weather.ready
                    ? root.weather.values.condition_text : root.weather.loading ? "Loading…" : "No data"
                font.pixelSize: root.expanded ? 19 : 15
                color: Caelestia.muted
                horizontalAlignment: temperature.horizontalAlignment
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            UiText {
                visible: root.expanded && root.weather.ready
                text: "Feels like " + root.weather.values.feelslike + "    Humidity " + root.weather.values.humidity
                    + "    Wind " + root.weather.values.wind
                color: Caelestia.muted
                font.pixelSize: 15
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.expanded
        TextField {
            id: field
            font.family: Typography.sans
            width: 709; height: 48
            placeholderText: "Search for a city…"
            Accessible.name: "Search for a city"
            leftPadding: 18
            verticalAlignment: TextInput.AlignVCenter
            font.pixelSize: 16
            color: Caelestia.text
            selectionColor: Caelestia.primary
            selectedTextColor: Caelestia.primaryInk
            placeholderTextColor: Caelestia.muted
            background: Rectangle { radius: 20; color: Caelestia.high }
            onTextEdited: root.weather.search(text.trim())
            onAccepted: if (root.picking && !root.weather.searching && root.weather.searchResults.length)
                root.pick(root.weather.searchResults[0])
        }
        DashboardButton {
            x: 720
            width: 48; height: 48
            text: "Refresh weather"
            glyph: Symbols.refresh
            filled: true
            enabled: root.weather.hasLocation && !root.weather.loading
            onClicked: root.weather.refresh()
        }
        UiText {
            y: 310
            width: parent.width
            visible: !root.weather.hasLocation && !root.picking
            color: Caelestia.muted
            text: "Search for your city to see the seven-day forecast."
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 15
        }
        ListView {
            y: 60
            width: parent.width; height: 318
            clip: true
            visible: root.picking && !root.weather.searching
            model: root.weather.searchResults
            spacing: 4
            ScrollBar.vertical: ScrollBar {}
            delegate: DashboardButton {
                required property var modelData
                width: ListView.view.width; height: 44
                text: [modelData.name, modelData.region].filter(Boolean).join(", ")
                onClicked: root.pick(modelData)
            }
        }
        Row {
            y: 271
            visible: !root.picking && root.weather.ready
            spacing: 8
            Repeater {
                model: root.weather.days
                delegate: Rectangle {
                    id: daily
                    required property var modelData
                    required property int index
                    width: (root.width - 6 * 8) / 7
                    height: 111; radius: 20
                    color: Caelestia.card
                    Column {
                        anchors.centerIn: parent
                        spacing: 9
                        UiText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: daily.index ? root.locale.dayName(daily.modelData.weekday, Locale.ShortFormat) : "Today"
                            color: Caelestia.text; font.pixelSize: 15
                        }
                        SkyIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            font.pixelSize: 26
                            condition: daily.modelData.condition
                        }
                        UiText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Math.round(daily.modelData.low) + "° / " + Math.round(daily.modelData.high) + "°"
                            color: Caelestia.muted; font.pixelSize: 14
                        }
                    }
                }
            }
        }
        UiText {
            anchors.bottom: parent.bottom
            width: parent.width
            text: root.picking ? root.weather.searchError || (root.weather.searching ? "Searching…"
                : !root.weather.searchResults.length ? "No results" : "")
                : root.weather.error || (root.weather.ready ? "Forecast from Open-Meteo" : "")
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Caelestia.muted; font.pixelSize: 13
        }
    }
    function pick(place) {
        weather.setLocation(place)
        field.clear()
    }
}
