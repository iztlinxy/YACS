import QtQuick
import Yasb.Bar
import "FrameState" as Shared
import "../../settings"

Canvas {
    id: root
    required property BarBase bar
    required property color ink
    readonly property var sides: Shared.FrameState.widths[bar.screenName] ?? {}
    readonly property real leftWidth: sides.left ?? 48
    readonly property real rightWidth: sides.right ?? Desktop.frameLine

    onLeftWidthChanged: requestPaint()
    onRightWidthChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function paintCorner(ctx, sideWidth, line, radius) {
        ctx.fillRect(0, line, sideWidth, height - line)
        if (radius <= 0) return
        ctx.beginPath()
        ctx.moveTo(sideWidth, line)
        ctx.lineTo(sideWidth + radius, line)
        ctx.arc(sideWidth + radius, line + radius, radius, -Math.PI / 2, -Math.PI, true)
        ctx.closePath()
        ctx.fill()
    }

    onPaint: {
        const ctx = getContext("2d")
        const line = Desktop.frameLine
        const radius = Math.max(0, Math.min(20, height - line))
        ctx.reset()
        if (bar.edge === "bottom") { ctx.translate(0, height); ctx.scale(1, -1) }
        ctx.fillStyle = ink
        ctx.fillRect(0, 0, width, line)
        paintCorner(ctx, leftWidth, line, radius)
        ctx.translate(width, 0)
        ctx.scale(-1, 1)
        paintCorner(ctx, rightWidth, line, radius)
    }
}
