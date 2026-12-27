pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

ColumnLayout {
    id: root
    required property string screenName
    signal revealRequested(Item item)
    property string launchError: ""
    spacing: 12

    SettingsCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Language"
            font.pixelSize: 14
            color: Caelestia.text
        }
        RegionText {
            Layout.fillWidth: true
            text: "YACS interface language: English. Windows display language is managed in Windows Settings."
        }
        SettingsAction {
            id: languageButton
            Layout.preferredWidth: Math.min(220, root.width - 28)
            text: "Windows language settings"
            glyph: Symbols.open_in_new
            onClicked: root.launchError = Qt.openUrlExternally("ms-settings:regionlanguage")
                ? "" : "Could not open Windows language settings."
            onActiveFocusChanged: if (activeFocus) root.revealRequested(languageButton)
        }
        RegionText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.launchError
            color: Caelestia.error
        }
    }

    SettingsCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Regional formats"
            font.pixelSize: 14
            color: Caelestia.text
        }
        RegionText {
            Layout.fillWidth: true
            text: "Choose the locale used for calendar names and date formatting."
        }
        RegionChoice {
            id: localeChoice
            Layout.fillWidth: true
            names: ["English (United States)", "English (United Kingdom)", "Spanish (Spain)",
                "Spanish (Mexico)", "French (France)", "German (Germany)", "Portuguese (Brazil)"]
            current: Desktop.regionLocales.indexOf(Desktop.localeName)
            onChosen: index => Desktop.setRegionLocale(Desktop.regionLocales[index])
            onActiveFocusChanged: if (activeFocus) root.revealRequested(localeChoice)
        }
        SettingRow {
            id: clock
            Layout.fillWidth: true
            text: "24-hour clock"
            selected: Desktop.enabled("clock24")
            grouped: true
            onClicked: Desktop.toggle("clock24")
            onActiveFocusChanged: if (activeFocus) root.revealRequested(clock)
        }
    }

    SettingsCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Weather"
            font.pixelSize: 14
            color: Caelestia.text
        }
        RegionChoice {
            id: unitChoice
            Layout.fillWidth: true
            names: ["Metric (°C, km/h)", "Imperial (°F, mph)"]
            current: Desktop.weatherUnits === "imperial" ? 1 : 0
            onChosen: index => Desktop.setWeatherUnits(index === 1 ? "imperial" : "metric")
            onActiveFocusChanged: if (activeFocus) root.revealRequested(unitChoice)
        }
        RegionText {
            Layout.fillWidth: true
            text: "Choose or change your weather city in the dashboard."
        }
        SettingsAction {
            id: weatherButton
            Layout.preferredWidth: Math.min(210, root.width - 28)
            text: "Open weather"
            glyph: Symbols.cloud
            onClicked: {
                Desktop.openDashboard(root.screenName, 3)
                root.Window.window?.close()
            }
            onActiveFocusChanged: if (activeFocus) root.revealRequested(weatherButton)
        }
    }


    component RegionText: UiText {
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        color: Caelestia.muted
    }
    component RegionChoice: ComboBox {
        id: choice
        required property var names
        required property int current
        signal chosen(int index)
        model: names
        currentIndex: current
        Accessible.name: currentText
        font.family: Typography.sans
        font.pixelSize: 14
        implicitHeight: 36
        leftPadding: 12
        rightPadding: 36
        background: Rectangle {
            radius: 10
            color: Caelestia.high
            border.width: choice.visualFocus ? 2 : 1
            border.color: choice.visualFocus ? Caelestia.primary : Caelestia.divider
        }
        contentItem: UiText {
            text: choice.currentText
            verticalAlignment: Text.AlignVCenter
            color: Caelestia.text
            font.pixelSize: 14
            elide: Text.ElideRight
        }
        indicator: MaterialIcon {
            x: choice.width - width - 12
            anchors.verticalCenter: parent.verticalCenter
            text: choice.popup.visible ? Symbols.expand_less : Symbols.expand_more
            color: Caelestia.muted
            font.pixelSize: 18
        }
        delegate: ItemDelegate {
            id: entry
            required property string modelData
            required property int index
            width: choice.width - 12
            height: 42
            leftPadding: 12
            rightPadding: 12
            text: modelData
            highlighted: choice.highlightedIndex === index
            contentItem: UiText {
                text: entry.text
                font.pixelSize: 14
                color: Caelestia.text
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                color: choice.currentIndex === entry.index ? Caelestia.primaryContainer
                    : entry.highlighted || entry.hovered ? Caelestia.highest : "transparent"
                radius: 9
            }
        }
        popup: Popup {
            y: choice.height + 4
            width: choice.width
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
    }
}
