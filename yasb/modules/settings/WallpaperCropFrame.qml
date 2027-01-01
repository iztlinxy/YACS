pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"

Item {
    id: root
    required property real cropX
    required property real cropY
    required property real outputAspect
    required property bool showGrid
    signal positionRequested(real x, real y)

    component Shade: Rectangle { color: Qt.alpha(Caelestia.scrim, 0.58) }
    Shade { width: cropFrame.x; height: parent.height }
    Shade { x: cropFrame.x + cropFrame.width; width: parent.width - x; height: parent.height }
    Shade { x: cropFrame.x; width: cropFrame.width; height: cropFrame.y }
    Shade { x: cropFrame.x; y: cropFrame.y + cropFrame.height; width: cropFrame.width; height: parent.height - y }
    Rectangle {
        id: cropFrame
        objectName: "wallhavenCropFrame"
        x: (parent.width - width) * root.cropX
        y: (parent.height - height) * root.cropY
        width: Math.min(parent.width, parent.height * root.outputAspect)
        height: width / root.outputAspect
        color: "transparent"
        border.width: activeFocus ? 3 : 2
        border.color: Caelestia.primary
        activeFocusOnTab: true
        Accessible.role: Accessible.Pane
        Accessible.name: "Crop frame. Drag or use arrow keys to move."
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) root.positionRequested(root.cropX - 0.02, root.cropY)
            else if (event.key === Qt.Key_Right) root.positionRequested(root.cropX + 0.02, root.cropY)
            else if (event.key === Qt.Key_Up) root.positionRequested(root.cropX, root.cropY - 0.02)
            else if (event.key === Qt.Key_Down) root.positionRequested(root.cropX, root.cropY + 0.02)
            else return
            event.accepted = true
        }
        Repeater {
            model: root.showGrid ? 4 : 0
            delegate: Rectangle {
                required property int index
                readonly property bool vertical: index < 2
                readonly property real fraction: (index % 2 + 1) / 3
                x: vertical ? parent.width * fraction : 0
                y: vertical ? 0 : parent.height * fraction
                width: vertical ? 1 : parent.width
                height: vertical ? parent.height : 1
                color: Qt.alpha(Caelestia.darkPalette.text, 0.45)
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.SizeAllCursor
            preventStealing: true
            property point startPoint
            property real startX: 0.5
            property real startY: 0.5
            onPressed: mouse => {
                cropFrame.forceActiveFocus()
                startPoint = mapToItem(root, mouse.x, mouse.y)
                startX = root.cropX
                startY = root.cropY
            }
            onPositionChanged: mouse => {
                if (!pressed) return
                const point = mapToItem(root, mouse.x, mouse.y)
                const dx = root.width - cropFrame.width, dy = root.height - cropFrame.height
                root.positionRequested(dx > 0.001 ? startX + (point.x - startPoint.x) / dx : root.cropX,
                    dy > 0.001 ? startY + (point.y - startPoint.y) / dy : root.cropY)
            }
        }
    }
}
