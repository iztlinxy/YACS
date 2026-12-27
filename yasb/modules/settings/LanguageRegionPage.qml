pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../components"
import "../../settings"

ColumnLayout {
    id: root
    required property string screenName
    signal revealRequested(Item item)
    property string launchError: ""
    spacing: 12

    RegionCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Language"
            font.pixelSize: 20
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
        RegionText {
            Layout.fillWidth: true
            text: "YACS interface language: English. Windows display language is managed in Windows Settings."
        }
        ActionTile {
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

    RegionCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Regional formats"
            font.pixelSize: 20
            font.weight: Font.DemiBold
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

    RegionCard {
        Layout.fillWidth: true
        UiText {
            Layout.fillWidth: true
            text: "Weather"
            font.pixelSize: 20
            font.weight: Font.DemiBold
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
        ActionTile {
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

    component RegionCard: Rectangle {
        default property alias contents: body.data
        implicitHeight: body.implicitHeight + 28
        radius: 18
        color: Caelestia.card
        ColumnLayout {
            id: body
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10
        }
    }
    component RegionText: UiText {
        font.pixelSize: 14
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
        font.pixelSize: 15
        implicitHeight: 44
        background: Rectangle {
            radius: 14
            color: Caelestia.high
            border.width: choice.visualFocus ? 2 : 1
            border.color: choice.visualFocus ? Caelestia.primary : Caelestia.divider
        }
        contentItem: UiText {
            text: choice.currentText
            verticalAlignment: Text.AlignVCenter
            color: Caelestia.text
            font.pixelSize: 15
            elide: Text.ElideRight
        }
        indicator: MaterialIcon {
            x: choice.width - width - 12
            anchors.verticalCenter: parent.verticalCenter
            text: Symbols.expand_more
            color: Caelestia.muted
            font.pixelSize: 20
        }
        delegate: ItemDelegate {
            id: entry
            required property string modelData
            required property int index
            width: choice.width
            text: modelData
            highlighted: choice.highlightedIndex === index
            contentItem: UiText {
                text: entry.text
                font.pixelSize: 15
                color: Caelestia.text
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                color: entry.highlighted ? Caelestia.primaryContainer : Caelestia.card
                radius: 10
            }
        }
        popup: Popup {
            y: choice.height
            width: choice.width
            padding: 4
            implicitHeight: Math.min(contentItem.implicitHeight + 8, 260)
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: choice.popup.visible ? choice.delegateModel : null
                currentIndex: choice.highlightedIndex
                ScrollBar.vertical: ScrollBar {}
            }
            background: Rectangle { radius: 14; color: Caelestia.card; border.color: Caelestia.divider }
        }
        onActivated: index => chosen(index)
    }
}
