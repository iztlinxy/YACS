import QtQuick
import "../../../settings"

Canvas {
    id: ring
    required property real percent
    property bool open: false
    height: width
    onPercentChanged: requestPaint()
    onWidthChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()

    readonly property color accent: Caelestia.primary
    onAccentChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d"), c = width / 2
        const r = c * 0.91
        const start = open ? Math.PI * 0.75 : -Math.PI / 2
        const sweep = Math.PI * (open ? 1.5 : 2)
        ctx.reset()
        ctx.lineWidth = c * (open ? 0.12 : 0.14)
        ctx.lineCap = "round"
        ctx.strokeStyle = Caelestia.divider
        ctx.beginPath()
        ctx.arc(c, c, r, start, start + sweep)
        ctx.stroke()
        if (percent < 0) return
        const fraction = Math.min(1, percent / 100)
        if (fraction > 0) {
            ctx.beginPath()
            ctx.strokeStyle = Caelestia.primary
            ctx.arc(c, c, r, start, start + sweep * fraction)
            ctx.stroke()
        }
        const dot = open ? start + sweep : start - 0.36
        ctx.fillStyle = Caelestia.primary
        ctx.beginPath()
        ctx.arc(c + r * Math.cos(dot), c + r * Math.sin(dot), c * 0.046, 0, 2 * Math.PI)
        ctx.fill()
    }
}
