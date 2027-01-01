pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../settings"

ColumnLayout {
    id: root
    signal revealRequested(Item item)
    property string launchError: ""
    property var selectedLocation: null
    readonly property var systemLocale: Qt.locale()
    readonly property bool searchingCity: citySearch.text.trim().length > 1
    property WeatherForecast weather: WeatherForecast {
        locationId: "weather"
        units: Desktop.weatherUnits
        timeFormat: Desktop.enabled("clock24") ? "24h" : "12h"
        hideDecimal: true
        forecastDays: 7
    }
    spacing: 18

    CitySearch { id: cities; forecast: root.weather }

    function applyLocation() {
        if (!selectedLocation) return
        weather.setLocation(selectedLocation)
        citySearch.clear()
        selectedLocation = null
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SettingsHeading { text: "Language" }
        RegionRow {
            Layout.fillWidth: true
            title: "System language"
            description: "Windows locale (" + root.systemLocale.name + "). YACS interface: English."

            SettingsAction {
                id: languageButton
                Layout.preferredWidth: Math.min(190, root.width * 0.4)
                Layout.preferredHeight: 32
                text: root.systemLocale.nativeLanguageName || root.systemLocale.name
                glyph: Symbols.open_in_new
                Accessible.name: "Open Windows language settings"
                onClicked: root.launchError = Qt.openUrlExternally("ms-settings:regionlanguage")
                    ? "" : "Could not open Windows language settings."
                onActiveFocusChanged: if (activeFocus) root.revealRequested(languageButton)
            }
        }
        RegionText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.launchError
            color: Caelestia.error
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SettingsHeading { text: "Weather" }
        SettingsCard {
            Layout.fillWidth: true
            radius: 22

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                MaterialIcon {
                    text: Symbols.globe
                    font.pixelSize: 22
                    color: Caelestia.primary
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    UiText {
                        Layout.fillWidth: true
                        text: root.weather.hasLocation ? root.weather.location.name || "Weather location" : "Choose a location"
                        font.pixelSize: 14
                        color: Caelestia.text
                        elide: Text.ElideRight
                    }
                    RegionText {
                        Layout.fillWidth: true
                        text: root.weather.hasLocation ? root.weather.location.region || "Saved weather location"
                            : "No fixed location saved"
                    }
                }
            }

            TextField {
                id: citySearch
                objectName: "weatherCitySearch"
                Layout.fillWidth: true
                implicitHeight: 38
                placeholderText: "Search city or region"
                Accessible.name: placeholderText
                leftPadding: 34
                rightPadding: 36
                font.family: Typography.sans
                font.pixelSize: 13
                color: Caelestia.text
                placeholderTextColor: Caelestia.muted
                selectionColor: Caelestia.primary
                selectedTextColor: Caelestia.primaryInk
                background: Rectangle {
                    radius: height / 2
                    color: Caelestia.high
                    border.width: citySearch.activeFocus ? 1 : 0
                    border.color: Caelestia.primary
                }
                MaterialIcon {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: Symbols.search
                    font.pixelSize: 16
                    color: Caelestia.muted
                }
                SettingsAction {
                    anchors.right: parent.right
                    anchors.rightMargin: 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    visible: citySearch.text.length > 0
                    iconOnly: true
                    text: "Clear search"
                    glyph: Symbols.close
                    onClicked: {
                        citySearch.clear()
                        root.selectedLocation = null
                        citySearch.forceActiveFocus()
                    }
                }
                onTextChanged: {
                    root.selectedLocation = null
                    cities.search(text)
                }
                onAccepted: {
                    if (!root.selectedLocation && cities.results.length)
                        root.selectedLocation = cities.results[0]
                    root.applyLocation()
                }
                onActiveFocusChanged: if (activeFocus) root.revealRequested(citySearch)
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: cities.results.length > 0
                spacing: 3

                Repeater {
                    model: cities.results
                    delegate: SettingsAction {
                        id: cityResult
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        text: [modelData.name, modelData.region].filter(Boolean).join(", ")
                        glyph: Symbols.globe
                        selected: root.selectedLocation === modelData
                        onClicked: root.selectedLocation = modelData
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(cityResult)
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SettingsAction {
                    id: applyButton
                    objectName: "applyWeatherLocation"
                    Layout.preferredWidth: Math.min(125, root.width * 0.35)
                    Layout.preferredHeight: 30
                    text: "Apply location"
                    enabled: !!root.selectedLocation
                    selected: enabled
                    onClicked: root.applyLocation()
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(applyButton)
                }
                SettingsAction {
                    id: clearButton
                    objectName: "clearWeatherLocation"
                    Layout.preferredWidth: Math.min(125, root.width * 0.35)
                    Layout.preferredHeight: 30
                    text: "Clear location"
                    enabled: root.weather.hasLocation
                    onClicked: {
                        root.weather.clearLocation()
                        citySearch.clear()
                        root.selectedLocation = null
                    }
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(clearButton)
                }
                RegionText {
                    Layout.fillWidth: true
                    text: root.selectedLocation ? root.selectedLocation.name : "No location selected"
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
            }
            RegionText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.searchingCity ? cities.error || (cities.busy ? "Searching…"
                    : !cities.results.length ? "No matching locations" : "") : root.weather.error
                color: cities.error || (!root.searchingCity && root.weather.error) ? Caelestia.error : Caelestia.muted
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SettingsHeading { text: "Units" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RegionRow {
                Layout.fillWidth: true
                title: "Temperature"
                description: "Units for weather temperatures"
                bottomLeftRadius: 4
                bottomRightRadius: 4
                RegionChoice {
                    objectName: "weatherUnitsChoice"
                    Layout.preferredWidth: 90
                    names: ["°C", "°F"]
                    current: Desktop.weatherUnits === "imperial" ? 1 : 0
                    Accessible.name: "Weather temperature units"
                    onChosen: index => Desktop.setWeatherUnits(index === 1 ? "imperial" : "metric")
                }
            }
            RegionRow {
                Layout.fillWidth: true
                title: "System temperatures"
                description: "Units for CPU and GPU temperatures"
                topLeftRadius: 4
                topRightRadius: 4
                RegionChoice {
                    objectName: "systemTemperatureChoice"
                    Layout.preferredWidth: 90
                    names: ["°C", "°F"]
                    current: Desktop.systemTemperatureUnit === "fahrenheit" ? 1 : 0
                    Accessible.name: "System temperature units"
                    onChosen: index => Desktop.setSystemTemperatureUnit(index === 1 ? "fahrenheit" : "celsius")
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SettingsHeading { text: "Time & date" }
        RegionRow {
            Layout.fillWidth: true
            title: "Regional format"
            description: "Dates and calendar labels"
            RegionChoice {
                objectName: "regionLocaleChoice"
                Layout.preferredWidth: Math.min(220, root.width * 0.5)
                names: Desktop.regionLocales.map(code => {
                    const locale = Qt.locale(code)
                    return locale.nativeLanguageName + " (" + code.split("_")[1] + ")"
                })
                current: Desktop.regionLocales.indexOf(Desktop.localeName)
                Accessible.name: "Regional format"
                onChosen: index => Desktop.setRegionLocale(Desktop.regionLocales[index])
            }
        }
        RegionRow {
            Layout.fillWidth: true
            title: "Clock format"
            description: "How times are shown across the shell"
            RegionChoice {
                objectName: "clockFormatChoice"
                Layout.preferredWidth: 125
                names: ["12-hour", "24-hour"]
                current: Desktop.enabled("clock24") ? 1 : 0
                Accessible.name: "Clock format"
                onChosen: index => { if ((index === 1) !== Desktop.enabled("clock24")) Desktop.toggle("clock24") }
            }
        }
    }

    component RegionText: UiText {
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        color: Caelestia.muted
    }
    component RegionRow: SettingsSurface {
        id: row
        required property string title
        property string description: ""
        default property alias controls: trailing.data
        implicitHeight: Math.max(50, labels.implicitHeight + 18)
        radius: 20

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 12

            ColumnLayout {
                id: labels
                Layout.fillWidth: true
                spacing: 4
                UiText {
                    Layout.fillWidth: true
                    text: row.title
                    font.pixelSize: 14
                    color: Caelestia.text
                    wrapMode: Text.WordWrap
                }
                RegionText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: row.description
                }
            }
            RowLayout {
                id: trailing
                spacing: 0
            }
        }
    }
    component RegionChoice: ComboBox {
        id: choice
        required property var names
        required property int current
        signal chosen(int index)
        model: names
        currentIndex: current
        font.family: Typography.sans
        font.pixelSize: 13
        implicitHeight: 32
        leftPadding: 12
        rightPadding: 40
        background: Rectangle {
            width: choice.width - 34
            height: choice.height
            radius: height / 2
            color: Caelestia.high
            border.width: choice.visualFocus ? 2 : 0
            border.color: Caelestia.primary
        }
        contentItem: UiText {
            text: choice.currentText
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            color: Caelestia.text
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        indicator: Rectangle {
            x: choice.width - width
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            radius: 10
            color: choice.hovered ? Caelestia.highest : Caelestia.high
            MaterialIcon {
                anchors.centerIn: parent
                text: choice.popup.visible ? Symbols.expand_less : Symbols.expand_more
                color: Caelestia.muted
                font.pixelSize: 18
            }
        }
        delegate: ItemDelegate {
            id: entry
            required property string modelData
            required property int index
            width: choice.popup.width - 12
            height: 38
            leftPadding: 12
            rightPadding: 12
            text: modelData
            highlighted: choice.highlightedIndex === index
            contentItem: UiText {
                text: entry.text
                font.pixelSize: 13
                color: Caelestia.text
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            background: Rectangle {
                color: choice.currentIndex === entry.index ? Caelestia.primaryContainer
                    : entry.highlighted || entry.hovered ? Caelestia.highest : "transparent"
                radius: 9
            }
        }
        popup: Popup {
            x: choice.width - width
            y: choice.height + 4
            width: Math.max(180, choice.width)
            padding: 6
            implicitHeight: Math.min(contentItem.implicitHeight + 12, 252)
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: choice.popup.visible ? choice.delegateModel : null
                currentIndex: choice.highlightedIndex
                ScrollBar.vertical: ScrollBar {}
            }
            background: Rectangle { radius: 15; color: Caelestia.high; border.color: Caelestia.divider }
        }
        onActivated: index => chosen(index)
        onActiveFocusChanged: if (activeFocus) root.revealRequested(choice)
    }
}
