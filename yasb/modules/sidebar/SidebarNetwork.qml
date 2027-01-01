pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../../components"
import "../../settings"

Button {
    id: root
    required property BarBase bar
    readonly property var primary: connections.primary
    readonly property string kind: primary.kind || "none"
    readonly property bool wireless: kind === "wifi" || kind === "none" && wifi.available
    readonly property string connectionHeading: kind === "mobile" ? "Mobile network"
        : kind === "other" ? "Network connection" : "Ethernet"
    readonly property string connectionName: primary.ssid || primary.name || primary.adapter || connectionHeading
    readonly property string connectionStatus: kind === "none" ? "Disconnected"
        : primary.connectivity === "internet" ? "Connected"
        : primary.connectivity === "constrained" ? "Sign-in required" : "No internet"
    readonly property string connectionIcon: kind === "wifi" ? signalIcon(primary.signal, Symbols.wifiLevels)
        : kind === "mobile" ? signalIcon(primary.signal, Symbols.cellularLevels)
        : kind === "ethernet" ? Symbols.lan : kind === "none" ? Symbols.wifi_off : Symbols.globe
    readonly property int networkRowHeight: 32
    property string settingsError: ""

    implicitWidth: 24
    implicitHeight: 22
    padding: 0
    hoverEnabled: true
    Accessible.name: kind === "none" ? "Network, disconnected" : connectionName + ", " + connectionStatus
    Accessible.expanded: panel.visible
    onClicked: togglePopup()

    function togglePopup() {
        if (root.Window.window?.visible) panel.toggle()
    }

    function signalIcon(quality: int, icons: list<string>): string {
        const level = Math.max(0, Math.min(icons.length - 1, Math.ceil(quality * icons.length / 100) - 1))
        return icons[level]
    }

    function openSettings(url: string) {
        if (Qt.openUrlExternally(url)) panel.close()
        else settingsError = "Could not open Windows Settings."
    }

    NetworkConnections { id: connections }
    WifiNetworks {
        id: wifi
        watching: panel.visible
        onStateChanged: if (!available || !enabled) join?.clear()
    }

    background: Rectangle {
        radius: height / 2
        color: root.down ? Qt.alpha(Caelestia.text, 0.18)
            : root.hovered || root.visualFocus ? Qt.alpha(Caelestia.text, 0.12) : "transparent"
    }
    contentItem: Item {
        MaterialIcon {
            anchors.centerIn: parent
            text: root.connectionIcon
            font.pixelSize: 16
            color: Caelestia.text
        }
        MaterialIcon {
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            visible: root.kind !== "none" && root.primary.connectivity !== "internet"
            text: Symbols.public_off
            font.pixelSize: 9
            color: Caelestia.tertiary
        }
    }

    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        title: "Network"
        heading: root.wireless ? "Wireless" : root.connectionHeading
        width: 344
        onVisibleChanged: if (!visible) {
            join.clear()
            networkMenu.close()
            root.settingsError = ""
        }

        ColumnLayout {
            width: parent.width
            visible: !root.wireless
            spacing: 6

            NetworkLabel {
                Layout.fillWidth: true
                text: root.connectionStatus + (root.primary.metered ? " Â· Metered" : "")
                color: Caelestia.muted
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: root.networkRowHeight
                spacing: 8
                MaterialIcon {
                    text: root.kind === "none" ? Symbols.lan : root.connectionIcon
                    font.pixelSize: 18
                    color: Caelestia.text
                }
                NetworkLabel {
                    Layout.fillWidth: true
                    text: root.kind === "none" ? "No active wired connection" : root.connectionName
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
                MaterialIcon {
                    text: root.kind === "none" ? Symbols.link_off : Symbols.link
                    font.pixelSize: 16
                    color: Caelestia.muted
                }
            }
            NetworkAction {
                Layout.fillWidth: true
                text: root.kind === "ethernet" || root.kind === "none" ? "Ethernet settings" : "Network settings"
                glyph: Symbols.settings
                onClicked: root.openSettings(root.kind === "ethernet" || root.kind === "none"
                    ? "ms-settings:network-ethernet" : "ms-settings:network")
            }
        }

        ColumnLayout {
            width: parent.width
            visible: wifi.available
            spacing: 6

            NetworkLabel {
                Layout.fillWidth: true
                visible: !root.wireless
                text: "Wireless"
            }
            RowLayout {
                Layout.fillWidth: true
                NetworkLabel {
                    Layout.fillWidth: true
                    text: wifi.enabled ? "Enabled" : "Disabled"
                    color: Caelestia.muted
                }
                Switch {
                    id: radio
                    implicitWidth: 44
                    implicitHeight: 24
                    padding: 0
                    checkable: false
                    checked: wifi.enabled
                    enabled: !wifi.connecting
                    Accessible.name: "Wi-Fi"
                    onClicked: wifi.setEnabled(!wifi.enabled)
                    indicator: Rectangle {
                        width: 44
                        height: 24
                        radius: height / 2
                        color: radio.checked ? Caelestia.primary : Caelestia.high
                        border.width: radio.visualFocus ? 2 : 0
                        border.color: Caelestia.text
                        Rectangle {
                            x: radio.checked ? parent.width - width - 2 : 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            radius: width / 2
                            color: radio.checked ? Caelestia.primaryInk : Caelestia.outline
                            Behavior on x { NumberAnimation { duration: Desktop.selectionMs; easing.type: Easing.OutQuart } }
                            MaterialIcon {
                                anchors.centerIn: parent
                                visible: radio.checked
                                text: Symbols.check
                                font.pixelSize: 14
                                color: Caelestia.primary
                            }
                        }
                    }
                }
            }
            NetworkLabel {
                Layout.fillWidth: true
                visible: wifi.enabled && !join.visible
                color: Caelestia.muted
                text: wifi.connecting ? "Connectingâ€¦" : list.count === 1 ? "1 network available"
                    : list.count > 1 ? list.count + " networks available"
                    : wifi.scanning ? "Looking for nearby networksâ€¦" : "No networks found"
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(count, 5) * root.networkRowHeight
                visible: wifi.enabled && count > 0 && !join.visible
                model: wifi.enabled ? wifi.networks : null
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar {}
                delegate: Button {
                    id: entry
                    required property int index
                    required property string ssid
                    required property int quality
                    required property bool hidden
                    required property bool secured
                    required property bool connected
                    required property bool known
                    required property bool autoConnect
                    readonly property string ipAddress: connected && root.kind === "wifi" && root.primary.ssid === ssid
                        ? root.primary.ipAddress || "" : ""
                    readonly property string details: (connected ? "Connected" : known ? "Saved" : secured ? "Secured" : "Open")
                        + (quality >= 0 ? " Â· " + quality + "% signal" : "") + (ipAddress ? " Â· " + ipAddress : "")

                    width: list.width - (list.count > 5 ? 8 : 0)
                    height: root.networkRowHeight
                    padding: 0
                    rightPadding: 2
                    hoverEnabled: true
                    enabled: !wifi.connecting
                    text: hidden ? "Hidden network" : ssid
                    Accessible.name: (connected ? "Disconnect from " : "Connect to ") + text
                    Accessible.description: details
                    ToolTip.visible: entry.hovered && !networkMenu.visible
                    ToolTip.delay: 550
                    ToolTip.text: entry.text + " Â· " + entry.details
                    onActiveFocusChanged: if (activeFocus) list.positionViewAtIndex(index, ListView.Contain)
                    onClicked: {
                        if (connected) wifi.disconnectNetwork()
                        else join.select(ssid, hidden, secured, known, autoConnect)
                    }
                    function showMenu() {
                        networkMenu.ssid = ssid
                        networkMenu.automatic = autoConnect
                        networkMenu.popup(entry, Math.max(0, width - networkMenu.width), height)
                    }
                    Keys.onPressed: event => {
                        if (known && event.key === Qt.Key_Menu) {
                            showMenu()
                            event.accepted = true
                        }
                    }
                    TapHandler {
                        enabled: entry.known
                        acceptedButtons: Qt.RightButton
                        onTapped: entry.showMenu()
                    }
                    background: Rectangle {
                        radius: 8
                        color: entry.down ? Caelestia.highest : entry.hovered ? Caelestia.high : "transparent"
                        border.width: entry.visualFocus ? 1 : 0
                        border.color: Caelestia.primary
                    }
                    contentItem: RowLayout {
                        spacing: 8
                        Item {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            MaterialIcon {
                                anchors.fill: parent
                                text: Symbols.wifi
                                font.pixelSize: 18
                                color: Qt.alpha(Caelestia.text, 0.24)
                            }
                            MaterialIcon {
                                anchors.fill: parent
                                text: root.signalIcon(entry.quality, Symbols.wifiLevels)
                                font.pixelSize: 18
                                color: Caelestia.text
                            }
                        }
                        Item {
                            Layout.preferredWidth: 14
                            Layout.preferredHeight: 14
                            MaterialIcon {
                                anchors.fill: parent
                                visible: entry.secured
                                text: Symbols.lock
                                font.pixelSize: 14
                                color: Caelestia.muted
                            }
                        }
                        NetworkLabel {
                            Layout.fillWidth: true
                            text: entry.text
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                            font.weight: entry.connected ? Font.DemiBold : Font.Normal
                        }
                        Rectangle {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            radius: width / 2
                            color: entry.connected ? Caelestia.primaryContainer : "transparent"
                            MaterialIcon {
                                anchors.centerIn: parent
                                text: entry.connected ? Symbols.link_off : Symbols.link
                                font.pixelSize: 16
                                color: entry.connected ? Caelestia.primary : Caelestia.muted
                            }
                        }
                    }
                }
            }
            SidebarWifiJoin {
                id: join
                Layout.fillWidth: true
                monitor: wifi
            }
            NetworkAction {
                Layout.fillWidth: true
                text: wifi.scanning ? "Scanningâ€¦" : "Rescan networks"
                glyph: Symbols.wifi_find
                enabled: wifi.enabled && !wifi.scanning && !wifi.connecting
                onClicked: wifi.scan()
            }
            NetworkLabel {
                Layout.fillWidth: true
                visible: wifi.error !== ""
                text: root.wifiErrors[wifi.error] || wifi.error
                color: Caelestia.error
            }
            NetworkAction {
                Layout.fillWidth: true
                visible: wifi.error === "accessDenied"
                text: "Open location settings"
                glyph: Symbols.settings
                onClicked: root.openSettings("ms-settings:privacy-location")
            }
        }
        NetworkLabel {
            width: parent.width
            visible: text !== ""
            text: root.settingsError
            color: Caelestia.error
        }
        Menu {
            id: networkMenu
            property string ssid: ""
            property bool automatic: false
            popupType: Popup.Item
            font.family: Typography.sans
            palette.text: Caelestia.text
            background: Rectangle {
                implicitWidth: 180
                radius: 12
                color: Caelestia.card
                border.color: Caelestia.divider
            }
            MenuItem {
                text: networkMenu.automatic ? "Disable auto-connect" : "Enable auto-connect"
                onTriggered: wifi.setAutoConnect(networkMenu.ssid, !networkMenu.automatic)
            }
            MenuItem {
                text: "Forget network"
                onTriggered: wifi.forget(networkMenu.ssid)
            }
        }
    }

    readonly property var wifiErrors: ({
        accessDenied: "Location services are turned off",
        scanFailed: "Could not search for networks",
        radioDenied: "Could not turn Wi-Fi on or off",
        connectFailed: "Could not connect",
        invalidCredential: "Wrong password",
        networkNotAvailable: "Network not available",
        timeout: "The connection timed out",
        accessRevoked: "Access to Wi-Fi was revoked",
        unsupportedAuthenticationProtocol: "This network's security is not supported"
    })

    component NetworkLabel: Text {
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        font.family: Typography.sans
        font.pixelSize: 14
        font.variableAxes: Typography.sansAxes
        color: Caelestia.text
    }
    component NetworkAction: ActionTile {
        id: action
        implicitHeight: 34
        selected: true
        contentItem: Item {
            Row {
                anchors.centerIn: parent
                spacing: 6
                MaterialIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: action.glyph
                    font.pixelSize: 16
                    color: Caelestia.primary
                }
                NetworkLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    text: action.text
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
