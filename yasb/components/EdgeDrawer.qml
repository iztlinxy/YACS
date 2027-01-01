pragma ComponentBehavior: Bound

import QtQuick

Item {
    id: root
    required property color ink
    required property real progress
    required property real curve
    property bool fromBottom: false
    default property alias content: body.data
    readonly property real travel: Math.round(height * (1 - progress))
    clip: true

    // Keep the joins on the frame while the full-size content slides past it.
    component Join: Canvas {
        id: joinCorner
        required property bool isRight
        width: root.curve
        height: width
        x: isRight ? root.width - width : 0
        y: root.fromBottom ? root.height - height : 0
        readonly property color ink: root.ink
        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        transform: Scale {
            origin.x: root.curve / 2
            origin.y: root.curve / 2
            xScale: joinCorner.isRight ? -1 : 1
            yScale: root.fromBottom ? -1 : 1
        }
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = ink
            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.lineTo(width, 0)
            ctx.lineTo(width, height)
            ctx.arc(0, height, width, 0, -Math.PI / 2, true)
            ctx.closePath()
            ctx.fill()
        }
    }

    readonly property Item leftJoin: Join { parent: root; isRight: false; opacity: root.joinOpacity }
    readonly property Item rightJoin: Join { parent: root; isRight: true; opacity: root.joinOpacity }
    readonly property real joinOpacity: Math.min(1, (height - travel) / Math.max(1, 2 * curve))
    readonly property Rectangle background: Rectangle {
        parent: root
        x: root.curve
        width: root.width - 2 * root.curve
        height: root.height
        y: root.fromBottom ? root.travel : -root.travel
        color: root.ink
        topLeftRadius: root.fromBottom ? root.curve : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.fromBottom ? 0 : root.curve
        bottomRightRadius: bottomLeftRadius
    }
    readonly property Item slidingBody: Item {
        id: body
        parent: root
        width: root.width
        height: root.height
        y: root.background.y
    }
}
