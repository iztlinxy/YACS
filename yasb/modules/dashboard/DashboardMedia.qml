pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import "../../components"
import Yasb
import Yasb.Bar
import Yasb.Widgets as Builtin

Rectangle {
    id: root
    required property bool expanded
    required property BarBase bar
    width: expanded ? 768 : 182
    height: 410
    radius: 52
    color: Caelestia.card
    NowPlaying { id: player; positionInterval: 1000 }

    Item {
        x: root.expanded ? 33 : 13
        y: root.expanded ? 66 : 14
        width: root.expanded ? 278 : 156
        height: width
        Canvas {
            anchors.fill: parent
            readonly property real fraction: player.duration > 0 ? Math.min(1, player.position / player.duration) : 0
            onFractionChanged: requestPaint()
            onWidthChanged: requestPaint()
            readonly property color accent: Caelestia.primary
            readonly property color track: Caelestia.divider
            readonly property color fill: Caelestia.secondaryContainer
            onAccentChanged: requestPaint()
            onTrackChanged: requestPaint()
            onFillChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"), c = width / 2
                ctx.reset()
                ctx.translate(c, c)
                ctx.scale(c / 78, c / 78)
                ctx.lineWidth = 5
                ctx.lineCap = "round"
                ctx.strokeStyle = track
                ctx.beginPath()
                ctx.arc(0, 0, 73, Math.PI, Math.PI * 2)
                ctx.stroke()
                ctx.strokeStyle = accent
                ctx.beginPath()
                ctx.arc(0, 0, 73, Math.PI, Math.PI * (1 + fraction))
                ctx.stroke()
                ctx.fillStyle = accent
                for (const x of [-73, 73]) {
                    ctx.beginPath()
                    ctx.arc(x, 0, 2.4, 0, Math.PI * 2)
                    ctx.fill()
                }
                ctx.fillStyle = fill
                ctx.beginPath()
                for (let i = 0; i <= 240; i++) {
                    const angle = i * Math.PI / 120
                    const r = 57 + 2 * Math.cos(12 * angle)
                    ctx.lineTo(r * Math.cos(angle), r * Math.sin(angle))
                }
                ctx.fill()
            }
        }
        Image {
            id: cover
            anchors.centerIn: parent
            width: parent.width * 0.51; height: width
            source: player.thumbnail
            sourceSize: Qt.size(300, 300)
            fillMode: Image.PreserveAspectFit
        }
        MaterialIcon {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            text: Symbols.music_note
            font.pixelSize: root.expanded ? 66 : 42
            color: Caelestia.muted
        }
    }

    Item {
        x: root.expanded ? 320 : 0
        width: root.expanded ? 432 : 182
        height: parent.height
        Column {
            x: 12; y: root.expanded ? 65 : 161
            width: parent.width - 24
            spacing: 6
            Repeater {
                model: [player.title || player.appName || "No music", player.artist || "Unknown artist",
                        player.albumTitle || player.appName || "Unknown album"]
                delegate: UiText {
                    required property string modelData
                    required property int index
                    width: parent.width
                    text: modelData
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    color: index === 0 ? Caelestia.text : Caelestia.muted
                    font.pixelSize: (index === 0 ? 18 : 15) + (root.expanded ? 6 : 0)
                    font.weight: index === 0 ? Font.DemiBold : Font.Normal
                }
            }
        }
        TrackSlider {
            visible: root.expanded
            enabled: player.canSeek && player.duration > 0
            Accessible.name: "Playback position"
            width: parent.width - 62
            anchors.horizontalCenter: parent.horizontalCenter
            y: 178
            to: Math.max(1, player.duration)
            value: player.position
            onMoved: player.seek(value)
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.expanded ? 238 : 250
            spacing: 4
            scale: root.expanded ? 1.25 : 1
            DashboardButton {
                width: 42; height: 42; filled: true
                glyph: Symbols.skip_previous; text: "Previous"
                enabled: player.canPrevious
                onClicked: player.previous()
            }
            DashboardButton {
                width: 62; height: 42; filled: true
                glyph: player.playing ? Symbols.pause : Symbols.play_arrow
                text: player.playing ? "Pause" : "Play"
                enabled: player.canPlayPause
                onClicked: player.playPause()
            }
            DashboardButton {
                width: 42; height: 42; filled: true
                glyph: Symbols.skip_next; text: "Next"
                enabled: player.canNext
                onClicked: player.next()
            }
        }
        Loader {
            id: spectrum
            anchors.horizontalCenter: parent.horizontalCenter
            y: 322
            active: root.visible && player.playing && Desktop.enabled("visualizer")
            sourceComponent: Builtin.AudioVisualizer {
                bar: root.bar
                settings.hideIdle: false
                settings.barCount: root.expanded ? 48 : 22
                settings.barWidth: 3
                settings.barGap: 3
                settings.graphHeight: 52
                settings.color: Caelestia.primary
                settings.edgeFade: 18
            }
        }
        Image {
            visible: !spectrum.active
            anchors.horizontalCenter: parent.horizontalCenter
            y: 306
            width: 124; height: 88
            source: "dashboard-cat.svg"
            sourceSize: Qt.size(248, 176)
            fillMode: Image.PreserveAspectFit
        }
    }
}
