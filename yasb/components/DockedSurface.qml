import QtQuick
import Yasb.Bar
import "../settings"

Canvas {
    id: root
    required property BarBase ownerBar
    property bool dockToBottom: false
    property bool spanFrame: false
    readonly property real curve: ownerBar.theme.popup.radius
    readonly property bool fromLeft: ownerBar.edge === "left"
    readonly property string popupSide: fromLeft ? "right" : "left"
    // Overlap the bottom edge of the frame by one pixel.
    readonly property real frameBottom: ownerBar.Screen.virtualY + ownerBar.Screen.height - Desktop.frameLine + 1
    readonly property color ink: ownerBar.theme.bar.background

    function position(panelWidth: real, panelHeight: real, anchorCenter: real, inset: real): point {
        const origin = ownerBar.mapToGlobal(0, 0)
        const x = fromLeft ? origin.x + ownerBar.width - 1 : origin.x - panelWidth + 1
        const bottomDocked = dockToBottom || spanFrame
        const top = (spanFrame ? ownerBar.Screen.virtualY : origin.y) + inset
        const bottom = (bottomDocked ? frameBottom : origin.y + ownerBar.height) - inset
        const y = bottomDocked ? bottom - panelHeight : Math.min(anchorCenter - panelHeight / 2, bottom - panelHeight)
        return Qt.point(Math.round(x), Math.round(Math.max(top, y)))
    }

    onInkChanged: requestPaint()
    onCurveChanged: requestPaint()
    onDockToBottomChanged: requestPaint()
    onSpanFrameChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: {
        const ctx = getContext("2d"), w = width, h = height
        const r = Math.min(curve, w / 3, h / 2)
        ctx.reset()
        if (!fromLeft) { ctx.translate(w, 0); ctx.scale(-1, 1) }
        ctx.fillStyle = ink
        ctx.beginPath()
        ctx.moveTo(0, 0)
        if (spanFrame) {
            ctx.lineTo(w, 0)
            ctx.arc(w, r, r, -Math.PI / 2, -Math.PI, true)
        } else {
            ctx.quadraticCurveTo(0, r, r, r)
        }
        if (dockToBottom || spanFrame) {
            if (!spanFrame) {
                ctx.lineTo(w - 2 * r, r)
                ctx.quadraticCurveTo(w - r, r, w - r, 2 * r)
            }
            ctx.lineTo(w - r, h - r)
            ctx.arc(w, h - r, r, Math.PI, Math.PI / 2, true)
            ctx.lineTo(0, h)
        } else {
            ctx.lineTo(w - r, r)
            ctx.quadraticCurveTo(w, r, w, 2 * r)
            ctx.lineTo(w, h - 2 * r)
            ctx.quadraticCurveTo(w, h - r, w - r, h - r)
            ctx.lineTo(r, h - r)
            ctx.quadraticCurveTo(0, h - r, 0, h)
        }
        ctx.closePath()
        ctx.fill()
    }
}
