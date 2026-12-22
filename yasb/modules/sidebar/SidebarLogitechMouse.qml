pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQml.Models
import Yasb
import Yasb.Bar
import "../../components"
import "../../settings"

Button {
    id: root
    required property BarBase bar
    property list<MouseDevice> devices: []
    readonly property list<MouseDevice> mice: devices.filter(device => device.kind === "mouse" || device.kind === "trackball")
    readonly property MouseDevice primaryMouse: mice.find(device => device.online) ?? mice[0] ?? null
    readonly property string deviceSummary: primaryMouse ? `${primaryMouse.name} · ${primaryMouse.batteryText} · ${primaryMouse.connectionText}`
        : monitor.loading ? qsTr("Looking for a Logitech mouse…") : qsTr("No Logitech mouse detected")

    implicitWidth: 28
    implicitHeight: 22
    padding: 0
    hoverEnabled: true
    text: qsTr("Logitech mouse")
    Accessible.name: text
    Accessible.description: deviceSummary
    Accessible.expanded: panel.visible
    onClicked: togglePopup()

    function togglePopup() {
        if (root.Window.window?.visible) panel.toggle()
    }

    LogitechMonitor { id: monitor }
    Instantiator {
        model: monitor.devices
        delegate: MouseDevice {}
        onObjectAdded: (index, object) => root.devices = [...root.devices, object as MouseDevice]
        onObjectRemoved: (index, object) => root.devices = root.devices.filter(device => device !== object)
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: height / 2
        color: root.hovered || root.visualFocus || panel.visible ? Caelestia.primaryContainer : "transparent"
    }
    contentItem: MaterialIcon {
        text: Symbols.mouse
        font.pixelSize: 16
        color: root.primaryMouse?.batteryColor ?? Caelestia.outline
    }

    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        width: 320
        title: root.mice.length > 1 ? qsTr("Logitech mice") : root.text

        MouseLabel {
            width: parent.width
            visible: root.mice.length === 0
            text: root.deviceSummary
            color: root.bar.theme.colors.textSecondary
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        Flickable {
            id: deviceList
            width: parent.width
            height: Math.min(rows.implicitHeight, 240)
            visible: root.mice.length > 0
            clip: true
            contentHeight: rows.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            Column {
                id: rows
                width: deviceList.width - (deviceList.contentHeight > deviceList.height ? 10 : 0)
                spacing: 6
                Repeater {
                    model: root.mice
                    delegate: Rectangle {
                        id: card
                        required property MouseDevice modelData
                        width: rows.width
                        height: details.implicitHeight + 20
                        radius: 14
                        color: root.bar.theme.colors.card

                        RowLayout {
                            id: details
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            MaterialIcon {
                                text: Symbols.mouse
                                font.pixelSize: 22
                                color: root.bar.theme.colors.accent
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                MouseLabel {
                                    Layout.fillWidth: true
                                    text: card.modelData.name || root.text
                                    elide: Text.ElideRight
                                    font.pixelSize: 13
                                    color: root.bar.theme.colors.text
                                }
                                MouseLabel {
                                    Layout.fillWidth: true
                                    text: card.modelData.connectionText
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: 11
                                    color: root.bar.theme.colors.textSecondary
                                }
                            }
                            MouseLabel {
                                text: card.modelData.batteryText
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: card.modelData.batteryColor
                            }
                        }
                    }
                }
            }
        }
        ActionTile {
            width: parent.width
            implicitHeight: 34
            text: monitor.loading ? qsTr("Refreshing…") : qsTr("Refresh")
            glyph: Symbols.refresh
            enabled: !monitor.loading
            onClicked: monitor.refresh()
        }
    }

    component MouseLabel: UiText {
        font.variableAxes: Typography.sansAxes
        textFormat: Text.PlainText
    }

    component MouseDevice: QtObject {
        required property string name
        required property string kind
        required property string connection
        required property bool online
        required property int percent
        required property string level
        required property bool charging
        required property bool full

        readonly property bool hasPercent: percent >= 0
        readonly property string batteryText: hasPercent ? `${percent}%` : level || (charging ? qsTr("Charging") : "—")
        readonly property string connectionText: {
            const transport = ({ receiver: qsTr("Receiver"), bluetooth: "Bluetooth", usb: "USB" })[connection] ?? connection
            const state = !online ? (hasPercent || level ? qsTr("Offline · Last reading") : qsTr("Offline"))
                : full ? qsTr("Fully charged")
                : charging ? qsTr("Charging") : qsTr("Connected")
            return transport ? `${transport} · ${state}` : state
        }
        readonly property color batteryColor: {
            const colors = root.bar.theme.colors
            if (!online) return colors.textSecondary
            if (charging) return colors.success
            if (hasPercent ? percent <= 10 : level === "critical") return colors.critical
            if (hasPercent ? percent <= 25 : level === "low") return colors.warning
            return hasPercent || level ? colors.accent : colors.textTertiary
        }
    }
}
