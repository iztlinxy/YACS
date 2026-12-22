pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../components"
import "../../settings"

ColumnLayout {
    id: root
    required property WifiNetworks monitor
    property var network: null
    readonly property bool needsPassword: !!network && network.secured && !network.known
    visible: network !== null
    spacing: 6

    function select(ssid: string, hidden: bool, secured: bool, known: bool, autoConnect: bool) {
        clear()
        network = { ssid, hidden, secured, known }
        automatic.checked = known ? autoConnect : true
        if (hidden) networkName.forceActiveFocus()
        else if (needsPassword) password.forceActiveFocus()
        else connectButton.forceActiveFocus()
    }

    function clear() {
        network = null
        networkName.clear()
        password.clear()
    }

    function submit() {
        if (!connectButton.enabled) return
        if (network.hidden) monitor.connectHidden(networkName.text.trim(), password.text, automatic.checked)
        else monitor.connectTo(network.ssid, password.text, automatic.checked)
        clear()
    }

    Text {
        Layout.fillWidth: true
        text: root.network?.hidden ? "Join a hidden network" : "Connect to " + (root.network?.ssid ?? "")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Typography.sans
        font.pixelSize: 13
        color: Caelestia.text
    }

    JoinField {
        id: networkName
        Layout.fillWidth: true
        visible: root.network?.hidden ?? false
        placeholderText: "Network name (SSID)"
        onAccepted: password.visible ? password.forceActiveFocus() : root.submit()
    }
    JoinField {
        id: password
        Layout.fillWidth: true
        visible: root.needsPassword || (root.network?.hidden ?? false)
        placeholderText: root.needsPassword ? "Password" : "Password (optional)"
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onAccepted: root.submit()
    }
    CheckBox {
        id: automatic
        text: "Connect automatically"
        font.family: Typography.sans
        palette.windowText: Caelestia.text
        indicator: Rectangle {
            x: automatic.leftPadding
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 6
            color: automatic.checked ? Caelestia.primaryContainer : Caelestia.card
            border.color: automatic.visualFocus ? Caelestia.primary : Caelestia.divider
            MaterialIcon {
                anchors.centerIn: parent
                visible: automatic.checked
                text: Symbols.check
                font.pixelSize: 14
                color: Caelestia.primary
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        ActionTile {
            Layout.fillWidth: true
            implicitHeight: 32
            text: "Cancel"
            onClicked: root.clear()
        }
        ActionTile {
            id: connectButton
            Layout.fillWidth: true
            implicitHeight: 32
            text: "Connect"
            selected: true
            enabled: root.visible && root.monitor.available && root.monitor.enabled && !root.monitor.connecting
                && (!networkName.visible || networkName.text.trim() !== "")
                && (!root.needsPassword || password.text !== "")
            onClicked: root.submit()
        }
    }

    component JoinField: TextField {
        id: field
        font.family: Typography.sans
        color: Caelestia.text
        placeholderTextColor: Caelestia.muted
        Accessible.name: placeholderText
        background: Rectangle {
            radius: 10
            color: Caelestia.card
            border.color: field.activeFocus ? Caelestia.primary : Caelestia.divider
        }
    }
}
