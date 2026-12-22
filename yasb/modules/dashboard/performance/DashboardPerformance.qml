pragma ComponentBehavior: Bound

import QtQuick
import "../../../settings"
import QtQuick.Controls
import Yasb
import "../../../services"

Item {
    id: root
    required property bool expanded
    signal requested()
    width: expanded ? 768 : 105
    height: expanded ? 410 : 278

    CpuMonitor { id: cpu; updateInterval: 2000 }
    MemoryMonitor { id: memory; updateInterval: 3000 }
    HardwareProbe { id: probe; active: root.visible; interval: root.expanded ? 10000 : 30000 }
    readonly property var drives: probe.data?.drives ?? []
    readonly property var systemDisk: drives.find(d => d.name === probe.data?.system) ?? drives[0]
    readonly property real cpuUsage: cpu.data.percent?.total ?? -1
    readonly property real ramUsage: memory.data.virtual?.percent ?? -1

    Loader {
        anchors.fill: parent
        active: root.expanded
        sourceComponent: PerformanceDetails {
            hardware: probe.data ?? ({})
            cpuUsage: root.cpuUsage
            frequency: cpu.data.freq ?? ({})
            ram: memory.data.virtual ?? ({})
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.expanded
        color: Caelestia.card
        radius: 16
    }
    Repeater {
        model: root.expanded ? [] : ["CPU", "RAM", "Disk"]
        delegate: Item {
            id: stat
            required property int index
            required property string modelData
            readonly property real percent: index === 0 ? root.cpuUsage : index === 1 ? root.ramUsage
                : root.systemDisk ? 100 * root.systemDisk.used / root.systemDisk.total : -1
            readonly property string label: modelData + "  " + (percent < 0 ? "—" : Math.round(percent) + " %")
            y: 10 + index * 86
            width: 105; height: 86
            Accessible.role: Accessible.Button
            Accessible.name: label
            Accessible.onPressAction: root.requested()
            ToolTip.text: label
            ToolTip.delay: 250
            ToolTip.visible: hover.hovered
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.requested() }
            PerformanceRing {
                anchors.centerIn: parent
                width: 78
                percent: stat.percent
                MaterialIcon {
                    anchors.centerIn: parent
                    text: stat.index === 0 ? Symbols.memory : stat.index === 1 ? Symbols.memory_alt : Symbols.hard_disk
                    color: stat.percent < 0 ? Caelestia.outline : Caelestia.text
                    font.pixelSize: 22
                }
            }
        }
    }
}
