pragma ComponentBehavior: Bound

import QtQuick
import "../../../settings"
import Yasb

Rectangle {
    id: root
    radius: 25
    color: Caelestia.card
    readonly property color upload: Caelestia.adaptive ? Caelestia.secondary
        : Caelestia.accent === "peach" ? Caelestia.rose : Caelestia.tertiary
    property var samples: []
    readonly property var stats: monitor.data
    readonly property bool online: !monitor.loading && !monitor.error && stats.connected

    NetworkTrafficMonitor {
        id: monitor
        interfaceName: "auto"
        updateInterval: 1000
        onDataChanged: {
            if (!data.connected) root.samples = []
            else root.samples = [...root.samples.slice(-39), Qt.point(data.downloadRate, data.uploadRate)]
            chart.requestPaint()
        }
    }
    function size(bytes) {
        if (!Number.isFinite(bytes) || bytes < 0) return "—"
        const units = ["B", "KiB", "MiB", "GiB", "TiB"]
        let index = 0
        while (bytes >= 1024 && index < units.length - 1) {
            bytes /= 1024
            index++
        }
        return bytes.toFixed(1) + " " + units[index]
    }
    UiText {
        x: 17; y: 15
        text: "Network"
        color: Caelestia.text
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }
    Canvas {
        id: chart
        x: 17; y: 53
        width: parent.width - 34; height: parent.height - 163
        onWidthChanged: requestPaint()
        readonly property color accent: Caelestia.primary
        readonly property color uploadColor: root.upload
        onAccentChanged: requestPaint()
        onUploadColorChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), points = root.samples
            ctx.reset()
            if (points.length < 2) return
            const peak = Math.max(1, ...points.map(p => Math.max(p.x, p.y)))
            for (const key of ["y", "x"]) {
                ctx.beginPath()
                for (let i = 0; i < points.length; i++) {
                    const x = width * (40 - points.length + i) / 39
                    const y = height - 2 - points[i][key] * (height - 4) / peak
                    if (i === 0) ctx.moveTo(x, y)
                    else ctx.lineTo(x, y)
                }
                ctx.strokeStyle = key === "x" ? accent : uploadColor
                ctx.lineWidth = 1.5
                ctx.stroke()
                ctx.lineTo(width, height)
                ctx.lineTo(width * (40 - points.length) / 39, height)
                ctx.closePath()
                ctx.fillStyle = key === "x" ? Qt.alpha(accent, 0.12) : Qt.alpha(uploadColor, 0.08)
                ctx.fill()
            }
        }
        UiText {
            anchors.centerIn: parent
            visible: !root.online
            text: monitor.loading ? "Connecting…" : monitor.error ? "No data" : "Offline"
            color: Caelestia.muted
        }
    }
    Column {
        x: 17; y: parent.height - 100
        width: parent.width - 34
        spacing: 7
        Repeater {
            model: ["Download", "Upload", "Total"]
            delegate: Item {
                id: line
                required property int index
                required property string modelData
                width: root.width - 34
                height: 23
                Row {
                    id: caption
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    MaterialIcon {
                        visible: line.index !== 2
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.index === 0 ? Symbols.arrow_downward : Symbols.arrow_upward
                        color: Caelestia.muted
                        font.pixelSize: 14
                    }
                    UiText {
                        text: line.modelData
                        color: Caelestia.muted
                        font.pixelSize: 14
                    }
                }
                UiText {
                    font.family: Typography.mono
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    width: parent.width - caption.width - 4
                    font.pixelSize: line.index === 2 ? 12 : 14
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 10
                    color: Caelestia.text
                    text: !root.online ? "—" : line.index === 2
                        ? "↓" + root.size(root.stats.sessionDownloaded) + "  ↑" + root.size(root.stats.sessionUploaded)
                        : root.size(line.index === 0 ? root.stats.downloadRate : root.stats.uploadRate) + "/s"
                }
            }
        }
    }
}
