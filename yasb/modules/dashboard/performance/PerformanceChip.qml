import QtQuick
import "../../../settings"
import QtQuick.Controls

Rectangle {
    id: root
    required property string title
    required property string modelName
    required property real usage
    required property real temperature
    required property string fallback
    required property real fallbackPercent
    readonly property bool gpu: title === "GPU"
    readonly property bool thermal: temperature > 0
    readonly property real level: thermal ? temperature : fallbackPercent
    radius: 25
    color: Caelestia.card

    PerformanceRing {
        id: ring
        x: 15; y: 18
        width: 44
        percent: root.usage
        MaterialIcon {
            anchors.centerIn: parent
            font.pixelSize: 17
            text: root.gpu ? Symbols.developer_board : Symbols.memory
            color: Caelestia.text
        }
    }
    UiText {
        x: 70; y: 16
        text: root.title
        font.pixelSize: 18
        font.weight: Font.DemiBold
        color: Caelestia.text
    }
    UiText {
        x: 70; y: 42
        width: badge.x - x - 6
        text: root.modelName || "No data"
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.pixelSize: 14
        color: Caelestia.muted
        HoverHandler { id: hover }
        ToolTip.visible: truncated && hover.hovered
        ToolTip.text: text
        ToolTip.delay: 250
    }
    UiText {
        font.family: Typography.mono
        x: 18
        anchors.bottom: track.top
        anchors.bottomMargin: 8
        color: Caelestia.text
        font.pixelSize: 15
        text: root.thermal ? Desktop.systemTemperatureUnit === "fahrenheit"
            ? Math.round(root.temperature * 9 / 5 + 32) + " °F" : Math.round(root.temperature) + " °C" : root.fallback
        leftPadding: root.thermal ? 21 : 0
        MaterialIcon {
            visible: root.thermal
            anchors.verticalCenter: parent.verticalCenter
            text: Symbols.thermostat
            font.pixelSize: 16
            color: Caelestia.text
        }
    }
    Rectangle {
        id: track
        x: 18
        y: parent.height - 25
        width: Math.min(185, badge.x - x - 24)
        height: 7; radius: 4
        color: Caelestia.divider
        Rectangle {
            width: parent.width * Math.max(0, Math.min(100, root.level)) / 100
            height: parent.height; radius: 4
            color: Caelestia.text
        }
        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 3; height: 3; radius: 2
            color: Caelestia.muted
        }
    }
    UiText {
        anchors.horizontalCenter: badge.horizontalCenter
        y: 18
        text: "Usage"
        font.pixelSize: 14
        color: Caelestia.muted
    }
    Canvas {
        id: badge
        anchors.right: parent.right
        anchors.rightMargin: 12
        y: 43
        width: 90; height: 90
        readonly property color fill: root.gpu ? Caelestia.secondaryContainer : Caelestia.primaryContainer
        onFillChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = fill
            ctx.beginPath()
            for (let i = 0; i <= 200; i++) {
                const angle = Math.PI * i / 100
                const r = root.gpu ? 39 + 4.6 * Math.cos(10 * angle) : 39 - 4 * Math.cos(4 * angle)
                ctx.lineTo(45 + r * Math.cos(angle), 45 + r * Math.sin(angle))
            }
            ctx.closePath()
            ctx.fill()
        }
        UiText {
            font.family: Typography.mono
            anchors.centerIn: parent
            text: root.usage >= 0 ? Math.round(root.usage) + "%" : "—"
            font.pixelSize: 23
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
    }
}
