pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import "../../settings"

ColumnLayout {
    id: root
    required property bool active
    readonly property bool dialogVisible: joinDialog.visible
    property bool ethernet: false
    property string settingsError: ""
    signal revealRequested(Item item)

    visible: active
    spacing: 12

    function openWindowsSettings(page: string) {
        if (Qt.openUrlExternally(page)) {
            settingsError = ""
            root.Window.window?.close()
        } else {
            settingsError = "Could not open Windows Settings."
        }
    }

    WifiNetworks {
        id: wifi
        watching: root.active && !root.ethernet
    }
    readonly property bool canJoin: active && !ethernet && wifi.available && wifi.enabled
    onCanJoinChanged: if (!canJoin && joinDialog?.visible) joinDialog.close()
    NetworkConnections { id: connections }

    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        SettingsAction {
            id: wifiTab
            Layout.fillWidth: true
            text: "Wi-Fi"
            glyph: Symbols.wifi
            selected: !root.ethernet
            onClicked: root.ethernet = false
            onActiveFocusChanged: if (activeFocus) root.revealRequested(wifiTab)
        }
        SettingsAction {
            id: ethernetTab
            Layout.fillWidth: true
            text: "Ethernet"
            glyph: Symbols.lan
            selected: root.ethernet
            onClicked: root.ethernet = true
            onActiveFocusChanged: if (activeFocus) root.revealRequested(ethernetTab)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: !root.ethernet && wifi.available
        spacing: 6

        SettingsAction {
            Layout.fillWidth: true
            text: wifi.enabled ? "Turn off Wi-Fi" : "Turn on Wi-Fi"
            glyph: Symbols.wifi
            enabled: !wifi.connecting
            onClicked: wifi.setEnabled(!wifi.enabled)
        }
        SettingsAction {
            Layout.preferredWidth: 125
            text: wifi.scanning ? "Scanning…" : "Scan"
            glyph: Symbols.refresh
            enabled: wifi.enabled && !wifi.scanning && !wifi.connecting
            onClicked: wifi.scan()
        }
    }

    NetworkText {
        Layout.fillWidth: true
        visible: !root.ethernet && (!wifi.available || !wifi.enabled || wifi.networks.count === 0)
        text: !wifi.available ? "Wi-Fi is unavailable. Check the adapter and WLAN service in Windows."
            : !wifi.enabled ? "Wi-Fi is off."
            : wifi.scanning ? "Looking for nearby Wi-Fi networks…" : "No Wi-Fi networks found."
        color: Caelestia.muted
    }

    Column {
        id: wifiList
        objectName: "wifiList"
        Layout.fillWidth: true
        visible: !root.ethernet && wifi.available && wifi.enabled
        spacing: 5

        Repeater {
            model: wifiList.visible ? wifi.networks : null
            delegate: WifiNetworkRow { width: wifiList.width }
        }
    }

    NetworkText {
        Layout.fillWidth: true
        visible: !root.ethernet && wifi.connectingTo !== "" && wifi.connecting
        text: "Connecting to " + wifi.connectingTo + "…"
        color: Caelestia.muted
    }
    NetworkText {
        Layout.fillWidth: true
        visible: !root.ethernet && text !== ""
        text: wifi.error
        color: Caelestia.error
    }
    SettingsAction {
        Layout.fillWidth: true
        objectName: "wifiSettings"
        visible: !root.ethernet && (!wifi.available || wifi.error !== "")
        text: "Open Windows Wi-Fi settings"
        glyph: Symbols.settings
        onClicked: root.openWindowsSettings("ms-settings:network-wifi")
    }

    SettingsSurface {
        Layout.fillWidth: true
        visible: root.ethernet
        implicitHeight: ethernetDetails.implicitHeight + 24

        ColumnLayout {
            id: ethernetDetails
            readonly property var primary: connections.primary
            readonly property bool wired: primary?.kind === "ethernet"
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            NetworkText {
                Layout.fillWidth: true
                text: ethernetDetails.wired ? ethernetDetails.primary.name || ethernetDetails.primary.adapter || "Ethernet" : "Wired connection"
            }
            NetworkText {
                Layout.fillWidth: true
                text: {
                    if (!ethernetDetails.wired) return "View your wired adapters and IP settings in Windows."
                    const status = ethernetDetails.primary.connectivity
                    if (status === "internet") return "Connected"
                    if (status === "constrained") return "Sign-in required"
                    return "Connected without internet"
                }
                color: Caelestia.muted
            }
            NetworkText {
                Layout.fillWidth: true
                visible: text !== ""
                text: ethernetDetails.wired ? ethernetDetails.primary.ipAddress || "" : ""
                color: Caelestia.muted
            }
            SettingsAction {
                Layout.fillWidth: true
                text: "Open Windows Ethernet settings"
                glyph: Symbols.settings
                onClicked: root.openWindowsSettings("ms-settings:network-ethernet")
            }
        }
    }
    NetworkText {
        Layout.fillWidth: true
        visible: root.settingsError !== ""
        text: root.settingsError
        color: Caelestia.error
    }

    Popup {
        id: joinDialog
        property string ssid: ""
        property string networkName: ""
        property bool hiddenNetwork: false
        property bool secured: false
        property bool known: false
        property bool connected: false
        property WifiNetworkRow networkRow: null
        readonly property bool hasNetworkName: !hiddenNetwork || networkField.text.trim() !== ""
        readonly property bool hasCredentials: !secured || known || passwordField.text !== ""
        readonly property bool ready: root.canJoin && !wifi.connecting
            && (connected ? networkRow?.connected === true : hasNetworkName && hasCredentials)

        anchors.centerIn: Overlay.overlay
        width: Math.min(380, root.width)
        implicitHeight: joinForm.implicitHeight + 2 * padding
        padding: 16
        modal: true
        focus: true
        onOpened: {
            if (networkField.visible) networkField.forceActiveFocus()
            else if (passwordField.visible) passwordField.forceActiveFocus()
            else submitButton.forceActiveFocus()
        }
        onAboutToHide: {
            networkField.clear()
            passwordField.clear()
        }
        onClosed: if (root.active) networkRow?.forceActiveFocus()

        function selectNetwork(entry: WifiNetworkRow) {
            networkRow = entry
            ssid = entry.ssid
            networkName = entry.text
            hiddenNetwork = entry.hidden
            secured = entry.secured
            known = entry.known
            connected = entry.connected
            automatic.checked = entry.autoConnect
            open()
        }

        function submit() {
            if (!ready) return
            if (connected) wifi.disconnectNetwork()
            else if (hiddenNetwork) wifi.connectHidden(networkField.text, passwordField.text, automatic.checked)
            else wifi.connectTo(ssid, passwordField.text, automatic.checked)
            close()
        }

        background: Rectangle {
            radius: 20
            color: Caelestia.surface
            border.color: Caelestia.divider
        }
        contentItem: ColumnLayout {
            id: joinForm
            spacing: 10

            NetworkText {
                Layout.fillWidth: true
                text: joinDialog.networkName
                font.pixelSize: 14
            }
            NetworkField {
                id: networkField
                objectName: "hiddenSsid"
                Layout.fillWidth: true
                visible: joinDialog.hiddenNetwork && !joinDialog.connected
                placeholderText: "Network name (SSID)"
                onAccepted: {
                    if (passwordField.visible) passwordField.forceActiveFocus()
                    else joinDialog.submit()
                }
            }
            NetworkField {
                id: passwordField
                Layout.fillWidth: true
                visible: !joinDialog.connected && (joinDialog.secured || joinDialog.hiddenNetwork)
                placeholderText: joinDialog.known || !joinDialog.secured ? "Password (optional)" : "Password"
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                onAccepted: joinDialog.submit()
            }
            CheckBox {
                id: automatic
                visible: !joinDialog.connected
                text: "Connect automatically"
                font.family: Typography.sans
                palette.windowText: Caelestia.text
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SettingsAction {
                    Layout.fillWidth: true
                    text: "Cancel"
                    onClicked: joinDialog.close()
                }
                SettingsAction {
                    id: submitButton
                    objectName: "joinNetwork"
                    Layout.fillWidth: true
                    text: joinDialog.connected ? "Disconnect" : "Connect"
                    enabled: joinDialog.ready
                    selected: true
                    onClicked: joinDialog.submit()
                }
            }
        }
    }

    component WifiNetworkRow: T.Button {
        id: entry
        required property string ssid
        required property bool hidden
        required property bool secured
        required property bool connected
        required property bool known
        required property bool autoConnect
        required property int quality

        readonly property string status: connected ? "Connected" : known ? "Saved" : secured ? "Secured" : "Open"

        implicitHeight: 58
        leftPadding: 12
        rightPadding: 12
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        enabled: !wifi.connecting
        text: hidden ? "Hidden network" : ssid
        Accessible.description: status + ", " + quality + "%"
        onClicked: joinDialog.selectNetwork(entry)
        onActiveFocusChanged: if (activeFocus) root.revealRequested(entry)

        background: SettingsSurface {
            color: entry.hovered ? Caelestia.high : entry.connected ? Caelestia.primaryContainer
                : Qt.alpha(Caelestia.card, Desktop.enabled("settingsTransparency") ? 0.4 : 1)
            border.width: entry.visualFocus ? 2 : 0
            border.color: Caelestia.primary
        }
        contentItem: RowLayout {
            spacing: 12

            MaterialIcon {
                text: entry.secured ? Symbols.lock : Symbols.wifi
                font.pixelSize: 16
                color: Caelestia.primary
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                NetworkText {
                    Layout.fillWidth: true
                    text: entry.text
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }
                NetworkText {
                    Layout.fillWidth: true
                    text: entry.status
                    font.pixelSize: 12
                    color: Caelestia.muted
                }
            }
            NetworkText {
                text: entry.quality + "%"
                color: Caelestia.muted
            }
        }
    }

    component NetworkText: UiText {
        color: Caelestia.text
        font.pixelSize: 14
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
    }

    component NetworkField: TextField {
        id: field
        font.family: Typography.sans
        font.pixelSize: 14
        leftPadding: 12
        rightPadding: 12
        implicitHeight: 36
        color: Caelestia.text
        placeholderTextColor: Caelestia.muted
        Accessible.name: placeholderText
        background: Rectangle {
            radius: 10
            color: Caelestia.high
            border.color: field.activeFocus ? Caelestia.primary : Caelestia.divider
        }
    }
}
