pragma ComponentBehavior: Bound

import QtQuick
import "../../../settings"
import QtQuick.Controls.Basic as Basic
import Yasb

Item {
    id: root
    required property var hardware
    required property real cpuUsage
    required property var frequency
    required property var ram
    readonly property var drives: hardware.drives ?? []
    property string selectedName: ""
    readonly property int selectedIndex: {
        const index = drives.findIndex(d => d.name === (selectedName || hardware.system))
        return index >= 0 ? index : drives.length ? 0 : -1
    }
    readonly property var drive: drives[selectedIndex] ?? ({})
    readonly property real mainWidth: battery.available ? width - batteryCard.width - 10 : width
    readonly property int rowY: 165

    function capacity(used, total) {
        if (!Number.isFinite(used) || !total) return "—"
        const gib = 1024 ** 3
        return (used / gib).toFixed(1) + " / " + (total / gib).toFixed(1) + " GiB"
    }

    GpuMonitor { id: graphics; updateInterval: 2000 }
    BatteryMonitor { id: battery; updateInterval: 5000 }

    PerformanceChip {
        width: (root.mainWidth - 10) / 2
        height: root.rowY - 10
        title: "CPU"
        modelName: root.hardware.cpu || ""
        usage: root.cpuUsage
        temperature: root.hardware.temperature ?? 0
        fallback: root.frequency.current > 0 ? (root.frequency.current / 1000).toFixed(2) + " GHz" : "—"
        fallbackPercent: root.frequency.max > 0 ? 100 * root.frequency.current / root.frequency.max : 0
    }
    PerformanceChip {
        x: width + 10
        width: (root.mainWidth - 10) / 2
        height: root.rowY - 10
        title: "GPU"
        modelName: graphics.available ? graphics.data.name : ""
        usage: graphics.available ? graphics.data.utilization : -1
        temperature: graphics.available ? graphics.data.temp : 0
        fallback: graphics.available && graphics.data.mem_total ? "VRAM  " + root.capacity(graphics.data.mem_used, graphics.data.mem_total) : "—"
        fallbackPercent: graphics.available && graphics.data.mem_total ? 100 * graphics.data.mem_used / graphics.data.mem_total : 0
    }

    component Meter: PerformanceRing {
        id: meter
        Column {
            anchors.centerIn: parent
            spacing: 1
            UiText {
                font.family: Typography.mono
                anchors.horizontalCenter: parent.horizontalCenter
                text: meter.percent >= 0 ? Math.round(meter.percent) + "%" : "—"
                font.pixelSize: 23
                font.weight: Font.DemiBold
                color: Caelestia.text
            }
            UiText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "In use"
                font.pixelSize: 13
                color: Caelestia.muted
            }
        }
        open: true
    }

    Rectangle {
        id: storage
        y: root.rowY
        width: Math.round(root.mainWidth * 0.38)
        height: root.height - y
        radius: 35
        color: Caelestia.card
        Meter {
            id: diskMeter
            x: 9; y: 33
            width: Math.min(116, storage.width * 0.41)
            percent: root.drive.total ? 100 * root.drive.used / root.drive.total : -1
        }
        Column {
            x: diskMeter.x + diskMeter.width + 5
            anchors.verticalCenter: diskMeter.verticalCenter
            width: parent.width - x - 9
            spacing: 7
            UiText {
                width: parent.width
                text: "Storage"
                color: Caelestia.text
                font.pixelSize: 17
                font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 13
            }
            UiText {
                font.family: Typography.mono
                width: parent.width
                text: root.capacity(root.drive.used, root.drive.total)
                font.pixelSize: 15
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                color: Caelestia.muted
            }
        }
        Basic.ComboBox {
            id: selector
            font.family: Typography.sans
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            width: parent.width - 52; height: 39
            enabled: count > 1
            Accessible.name: "Storage drive"
            model: root.drives.map(d => d.name)
            currentIndex: root.selectedIndex
            onActivated: index => root.selectedName = root.drives[index].name
            background: Rectangle {
                radius: 19
                color: selector.hovered ? Caelestia.highest : Caelestia.high
            }
            contentItem: UiText {
                text: selector.currentText ? "Drive " + selector.currentText : "No drives"
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Caelestia.text
            }
            indicator: MaterialIcon {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                visible: selector.enabled
                text: Symbols.expand_more
                font.pixelSize: 16
                color: Caelestia.muted
            }
            popup: Basic.Popup {
                y: -height - 4
                width: selector.width
                height: Math.min(160, choices.contentHeight + 8)
                padding: 4
                background: Rectangle { radius: 15; color: Caelestia.high }
                contentItem: ListView {
                    id: choices
                    clip: true
                    model: selector.delegateModel
                    currentIndex: selector.highlightedIndex
                    Basic.ScrollIndicator.vertical: Basic.ScrollIndicator {}
                }
            }
            delegate: Basic.ItemDelegate {
                id: option
                required property int index
                required property string modelData
                width: selector.width - 8; height: 34
                highlighted: selector.highlightedIndex === index
                contentItem: UiText {
                    text: "Drive " + option.modelData
                    color: Caelestia.text
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: 11
                    color: option.highlighted || option.hovered ? Caelestia.highest : "transparent"
                }
            }
        }
    }
    PerformanceNetwork {
        x: storage.width + 10
        y: root.rowY
        width: memory.x - x - 10
        height: root.height - y
    }
    Rectangle {
        id: memory
        x: root.mainWidth - width; y: root.rowY
        width: Math.max(128, Math.round(root.mainWidth * 0.19))
        height: root.height - y
        radius: 15
        color: Caelestia.card
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 19
            spacing: 7
            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: Symbols.memory_alt
                font.pixelSize: 18
                color: Caelestia.text
            }
            UiText {
                text: "Memory"
                font.pixelSize: 17
                font.weight: Font.DemiBold
                color: Caelestia.text
            }
        }
        Meter {
            anchors.centerIn: parent
            width: Math.min(110, parent.width - 22)
            percent: root.ram.percent ?? -1
        }
        UiText {
            font.family: Typography.mono
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 29
            width: parent.width - 12
            horizontalAlignment: Text.AlignHCenter
            text: root.capacity(root.ram.used, root.ram.total)
            color: Caelestia.muted
            font.pixelSize: 14
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 11
        }
    }

    Rectangle {
        id: batteryCard
        visible: battery.available
        anchors.right: parent.right
        width: 108; height: parent.height
        radius: 16
        color: Caelestia.high
        readonly property int charge: Math.max(0, Math.min(100, battery.data.percent ?? 0))
        readonly property string status: battery.data.charging ? "Charging"
            : charge === 100 ? "Fully charged" : battery.data.pluggedIn ? "Plugged in" : "In use"
        Accessible.role: Accessible.StaticText
        Accessible.name: "Battery " + charge + "%, " + status
        component BatteryText: Item {
            required property color ink
            Rectangle {
                x: 15; y: 20
                width: 13; height: 21; radius: 2
                color: parent.ink
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -3; width: 7; height: 3; color: parent.color }
            }
            UiText {
                x: 13; y: 45
                text: "Battery"
                color: parent.ink
                font.pixelSize: 16
            }
            UiText {
                anchors.right: parent.right; anchors.rightMargin: 11
                y: parent.height - 69
                text: batteryCard.status
                color: parent.ink
                font.pixelSize: 14
            }
            UiText {
                font.family: Typography.mono
                anchors.right: parent.right; anchors.rightMargin: 11
                y: parent.height - 49
                text: batteryCard.charge + "%"
                color: parent.ink
                font.pixelSize: 26
                font.weight: Font.DemiBold
                MaterialIcon {
                    anchors.right: parent.left; anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    visible: battery.data.charging
                    text: Symbols.bolt
                    color: parent.color
                    font.pixelSize: 17
                }
            }
        }
        BatteryText { anchors.fill: parent; ink: Caelestia.text }
        Item {
            anchors.bottom: parent.bottom
            width: parent.width
            height: parent.height * batteryCard.charge / 100
            clip: true
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width; height: batteryCard.height
                radius: batteryCard.radius
                color: Caelestia.primary
                BatteryText { anchors.fill: parent; ink: Caelestia.primaryInk }
            }
        }
    }
}
