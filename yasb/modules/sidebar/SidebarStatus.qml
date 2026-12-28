pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar
import Yasb.Common
import Yasb.Widgets as Builtin
import "../../settings"
import "../../services" as Services

Rectangle {
    id: root
    required property BarBase bar
    width: 28
    visible: status.implicitHeight > 0
    height: status.implicitHeight + 12
    radius: 14
    color: Caelestia.card
    readonly property font panelTitleFont: Qt.font({ family: Typography.sans, pixelSize: 14 })
    property BackdropPopup currentPanel: null

    component Icon: StatusItem {
        ownerBar: root.bar
        onPanelOpened: popup => {
            if (root.currentPanel !== popup) root.currentPanel?.close()
            root.currentPanel = popup
        }
    }

    Column {
        id: status
        anchors.centerIn: parent
        width: parent.width
        spacing: root.bar.height < 760 ? 1 : 4
        Icon {
            active: Desktop.enabled("updateIndicator") && Services.YacsUpdates.updateAvailable
            sourceComponent: SidebarUpdate { bar: root.bar }
        }
        Icon {
            active: Desktop.enabled("keyboard")
            sourceComponent: SidebarKeyboard { bar: root.bar }
        }
        Icon {
            active: Desktop.enabled("volume") || Desktop.enabled("microphone")
            height: (item as Item)?.implicitHeight ?? 22
            sourceComponent: SidebarAudio {
                bar: root.bar
                spacing: status.spacing
            }
        }
        Icon {
            active: Desktop.enabled("network")
            sourceComponent: SidebarNetwork { bar: root.bar }
        }
        Icon {
            active: Desktop.enabled("bluetooth")
            sourceComponent: Builtin.Bluetooth {
                bar: root.bar
                settings.popupTitleFont: root.panelTitleFont
                settings.popupSecondaryBackgroundColor: root.bar.theme.colors.card
                settings.label: ""
                settings.connectedColor: Caelestia.primary
                settings.offColor: Caelestia.outline
                settings.offIcon: Symbols.bluetooth_disabled
                settings.onIcon: Symbols.bluetooth
                settings.connectedIcon: Symbols.bluetooth_connected
                settings.popupIcons.devices: Symbols.devicesByKind
                settings.popupIcons.battery: [Symbols.battery_0_bar, Symbols.battery_2_bar,
                    Symbols.battery_4_bar, Symbols.battery_6_bar, Symbols.battery_full]
                settings.popupIcons.refresh: Symbols.refresh
            }
        }
        Icon {
            active: Desktop.enabled("logitechMouse")
            sourceComponent: SidebarLogitechMouse { bar: root.bar }
        }
        Icon {
            active: Desktop.enabled("battery")
            visible: (item as SidebarBattery)?.shown ?? false
            sourceComponent: SidebarBattery { bar: root.bar }
        }
        Icon {
            active: Desktop.enabled("powerPlans")
            sourceComponent: SidebarPowerPlans { bar: root.bar }
        }
    }
}
