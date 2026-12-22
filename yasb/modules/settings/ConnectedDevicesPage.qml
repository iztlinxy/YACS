pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import "../../components"
import "../../settings"

Column {
    id: root
    required property bool active
    signal revealRequested(Item item)

    property string expandedAddress: ""
    property string launchError: ""
    visible: active
    spacing: 14
    onActiveChanged: {
        expandedAddress = ""
        launchError = ""
    }

    function openBluetoothSettings() {
        if (Qt.openUrlExternally("ms-settings:bluetooth")) root.Window.window?.close()
        else launchError = "Could not open Windows Bluetooth settings."
    }

    BluetoothMonitor {
        id: bluetooth
        watching: root.active
        onStatusChanged: if (!radioOn) root.expandedAddress = ""
    }

    Rectangle {
        width: root.width
        height: deviceRows.implicitHeight
        color: Caelestia.card
        radius: 18

        Column {
            id: deviceRows
            width: parent.width

            SettingRow {
                id: power
                width: deviceRows.width
                text: "Bluetooth"
                grouped: true
                selected: bluetooth.radioOn
                enabled: !bluetooth.busy && !bluetooth.pending
                onClicked: bluetooth.setRadio(!bluetooth.radioOn)
                onActiveFocusChanged: if (activeFocus) root.revealRequested(power)
            }

            Repeater {
                id: savedDevices
                model: root.active && bluetooth.radioOn ? bluetooth.devices : null
                delegate: Column {
                    id: device
                    required property string address
                    required property string name
                    required property string kind
                    required property bool connected
                    required property bool canConnect
                    required property bool known
                    readonly property bool expanded: !!address && root.expandedAddress === address
                    readonly property bool working: bluetooth.pending === address
                    readonly property string status: working ? "Updating…" : connected ? "Connected" : "Saved"
                    width: deviceRows.width

                    Divider { width: device.width }
                    SettingsButton {
                        id: header
                        width: device.width
                        height: 60
                        text: device.name || "Bluetooth device"
                        description: device.status
                        accentDescription: device.connected
                        circularIcon: true
                        glyph: Symbols.devicesByKind[device.kind] ?? Symbols.bluetooth
                        trailingGlyph: Symbols.settings
                        Accessible.expanded: device.expanded
                        onClicked: {
                            if (!device.address) root.openBluetoothSettings()
                            else root.expandedAddress = device.expanded ? "" : device.address
                        }
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(header)
                    }
                    RowLayout {
                        id: actions
                        visible: device.expanded
                        width: device.width
                        onVisibleChanged: if (visible) Qt.callLater(reveal)
                        function reveal() {
                            if (visible) root.revealRequested(actions)
                        }

                        ActionTile {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 8
                            Layout.leftMargin: 8
                            visible: device.known && device.canConnect
                            text: device.connected ? "Disconnect" : "Connect"
                            selected: true
                            enabled: !bluetooth.pending && !bluetooth.busy
                            onClicked: {
                                if (device.connected) bluetooth.disconnectDevice(device.address)
                                else bluetooth.connectDevice(device.address)
                            }
                        }
                        ActionTile {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 8
                            Layout.rightMargin: 8
                            text: actions.width < 320 ? "Manage" : "Manage in Windows"
                            glyph: Symbols.open_in_new
                            onClicked: root.openBluetoothSettings()
                        }
                    }
                }
            }
            Divider { width: deviceRows.width }
            SettingsButton {
                id: pair
                width: deviceRows.width
                height: 46
                glyph: Symbols.add
                text: "Pair new device"
                onClicked: root.openBluetoothSettings()
                onActiveFocusChanged: if (activeFocus) root.revealRequested(pair)
            }
        }
    }

    Rectangle {
        width: root.width
        height: visibilityRows.implicitHeight
        color: Caelestia.card
        radius: 18

        // Windows manages these states outside YASB's BluetoothMonitor.
        Column {
            id: visibilityRows
            width: parent.width
            SettingRow {
                width: parent.width
                grouped: true
                text: "Discoverable"
                description: "Allow nearby devices to find this one"
                enabled: false
            }
            Divider { width: visibilityRows.width }
            SettingRow {
                width: parent.width
                grouped: true
                text: "Pairable"
                description: "Allow nearby devices to pair with this one"
                enabled: false
            }
        }
    }
    UiText {
        width: root.width
        visible: text !== ""
        text: root.launchError || bluetooth.error
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        color: Caelestia.error
    }

    component Divider: Rectangle {
        height: 2
        color: Caelestia.lowest
    }
}
