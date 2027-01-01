pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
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
    color: expanded ? "transparent" : Caelestia.card
    readonly property bool hasTrack: !!player.title.trim()
    readonly property bool showLyrics: expanded && hasTrack && Desktop.enabled("lyrics")
    NowPlaying { id: player; positionInterval: root.showLyrics ? 250 : 1000 }

    // Soft geometric accents behind the lyrics.
    Canvas {
        visible: root.expanded
        anchors.fill: parent
        opacity: 0.11
        readonly property color ink: Caelestia.text
        onInkChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = ink
            ctx.beginPath()
            ctx.moveTo(675, 110)
            ctx.quadraticCurveTo(692, 100, 692, 120)
            ctx.lineTo(692, 177)
            ctx.quadraticCurveTo(692, 197, 675, 187)
            ctx.lineTo(625, 158)
            ctx.quadraticCurveTo(608, 148, 625, 139)
            ctx.fill()
            ctx.beginPath()
            for (let i = 0; i <= 180; i++) {
                const a = i * Math.PI / 90, r = 30 + 1.5 * Math.cos(10 * a)
                ctx.lineTo(640 + r * Math.cos(a), 227 + r * Math.sin(a))
            }
            ctx.fill()
        }
    }
    Item {
        visible: root.expanded
        x: 258; width: 464; height: parent.height
        Canvas {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.hasTrack ? 28 : 103
            width: 104; height: 72
            readonly property color ink: Caelestia.text
            onInkChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.fillStyle = ink
                ctx.beginPath()
                ctx.moveTo(32, 1)
                ctx.lineTo(72, 1)
                ctx.quadraticCurveTo(81, 1, 86, 9)
                ctx.lineTo(100, 29)
                ctx.quadraticCurveTo(104, 36, 100, 43)
                ctx.lineTo(86, 63)
                ctx.quadraticCurveTo(81, 71, 72, 71)
                ctx.lineTo(32, 71)
                ctx.quadraticCurveTo(23, 71, 18, 63)
                ctx.lineTo(4, 43)
                ctx.quadraticCurveTo(0, 36, 4, 29)
                ctx.lineTo(18, 9)
                ctx.quadraticCurveTo(23, 1, 32, 1)
                ctx.fill()
            }
            MaterialIcon {
                anchors.centerIn: parent
                text: Symbols.queue_music
                font.pixelSize: 44
                color: Caelestia.surface
            }
        }
        Loader {
            y: 113
            width: parent.width; height: 154
            active: root.showLyrics
            sourceComponent: DashboardLyrics {
                artist: player.artist
                title: player.title
                seconds: player.position
                duration: player.duration
            }
        }
        Column {
            visible: !root.showLyrics
            y: root.hasTrack ? 140 : 189
            width: parent.width
            spacing: 8
            Repeater {
                model: root.hasTrack ? [player.title, player.artist] : ["Nothing playing", "Play something to see lyrics here"]
                delegate: UiText {
                    required property string modelData
                    required property int index
                    width: parent.width
                    text: modelData
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.pixelSize: index ? 17 : 29
                    color: index ? Caelestia.muted : Caelestia.text
                }
            }
        }
    }

    Item {
        x: root.expanded ? 28 : 13
        y: root.expanded ? (root.hasTrack ? 42 : 103) : 14
        width: root.expanded ? 204 : 156
        height: width
        Canvas {
            anchors.fill: parent
            readonly property real fraction: player.duration > 0 ? Math.min(1, player.position / player.duration) : 0
            onFractionChanged: requestPaint()
            onWidthChanged: requestPaint()
            readonly property color accent: Caelestia.primary
            readonly property color track: Caelestia.divider
            onAccentChanged: requestPaint()
            onTrackChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d"), c = width / 2
                ctx.reset()
                ctx.translate(c, c)
                ctx.scale(c / 78, c / 78)
                if (root.expanded) {
                    for (let i = 0; i < 64; i++) {
                        const a = i * Math.PI / 32 - Math.PI / 2
                        const r = 72 + 2.6 * Math.cos(8 * a)
                        ctx.fillStyle = i / 64 < fraction ? accent : Caelestia.text
                        ctx.beginPath()
                        ctx.arc(r * Math.cos(a), r * Math.sin(a), 1.45, 0, Math.PI * 2)
                        ctx.fill()
                    }
                    return
                }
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
            }
        }
        Canvas {
            id: coverMask
            anchors.centerIn: parent
            width: parent.width * (root.expanded ? 0.86 : 118 / 156)
            height: width
            layer.enabled: true
            readonly property color fill: root.expanded ? Caelestia.high : Caelestia.secondaryContainer
            onFillChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                ctx.translate(width / 2, height / 2)
                ctx.scale(width / 118, height / 118)
                ctx.fillStyle = fill
                ctx.beginPath()
                for (let i = 0; i <= 240; i++) {
                    const angle = i * Math.PI / 120
                    const r = root.expanded ? 56.5 + 2.5 * Math.cos(8 * angle) : 57 + 2 * Math.cos(12 * angle)
                    ctx.lineTo(r * Math.cos(angle), r * Math.sin(angle))
                }
                ctx.fill()
            }
        }
        Image {
            id: cover
            anchors.centerIn: parent
            width: coverMask.width; height: width
            source: player.thumbnail
            sourceSize: Qt.size(300, 300)
            fillMode: Image.PreserveAspectCrop
            clip: true
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: coverMask
            }
        }
        MaterialIcon {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            text: root.expanded ? Symbols.media_placeholder : Symbols.music_note
            font.pixelSize: root.expanded ? 66 : 42
            color: Caelestia.muted
        }
    }

    Item {
        x: root.expanded ? 258 : 0
        width: root.expanded ? 464 : 182
        height: parent.height
        Column {
            visible: !root.expanded || (root.hasTrack && root.showLyrics)
            x: root.expanded ? -241 : 12; y: root.expanded ? 254 : 161
            width: root.expanded ? 226 : parent.width - 24
            spacing: 6
            Repeater {
                model: root.expanded ? [player.title, player.artist] : [player.title || player.appName || "No music", player.artist || "Unknown artist",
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
                    font.pixelSize: index === 0 ? 18 : 15
                    font.weight: index === 0 ? Font.DemiBold : Font.Normal
                }
            }
        }
        TrackSlider {
            visible: root.expanded && root.hasTrack
            enabled: player.canSeek && player.duration > 0
            Accessible.name: "Playback position"
            width: parent.width - 62
            anchors.horizontalCenter: parent.horizontalCenter
            y: 276
            to: Math.max(1, player.duration)
            value: player.position
            onMoved: player.seek(value)
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !root.expanded || root.hasTrack || player.canPlayPause
            y: root.expanded ? 333 : 250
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
            anchors.horizontalCenterOffset: root.expanded ? -360 : 0
            y: 322
            active: root.visible && player.playing && Desktop.enabled("visualizer")
            sourceComponent: Builtin.AudioVisualizer {
                bar: root.bar
                settings.hideIdle: false
                settings.barCount: root.expanded ? 32 : 22
                settings.barWidth: 3
                settings.barGap: 3
                settings.graphHeight: 52
                settings.color: Caelestia.primary
                settings.edgeFade: 18
            }
        }
        Image {
            visible: !root.expanded && !spectrum.active
            anchors.horizontalCenter: parent.horizontalCenter
            y: 306
            width: 124; height: 88
            source: "dashboard-cat.svg"
            sourceSize: Qt.size(248, 176)
            fillMode: Image.PreserveAspectFit
        }
    }
}
