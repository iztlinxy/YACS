pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Bar
import "../../settings"

PathView {
    id: root
    required property BarBase bar
    required property var images
    signal chosen(string path)
    signal navigationStarted()
    signal browsed(string path)

    readonly property real tileWidth: Math.min(320, Math.max(140, (height - 48) * 16 / 9))
    readonly property int repeats: images.length > 1 ? Math.max(1, Math.ceil((pathItemCount + 1) / images.length)) : 1
    readonly property string currentPath: images.length && currentIndex >= 0 ? images[currentIndex % images.length].path : ""
    // Repeat small libraries so items wrap outside the clipped viewport.
    model: repeats > 1 ? Array.from({ length: images.length * repeats }, (_, index) => images[index % images.length]) : images
    clip: true
    pathItemCount: Math.ceil(width / (tileWidth + 8)) + 2
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange
    highlightMoveDuration: Desktop.feedbackMs
    movementDirection: PathView.Shortest
    snapMode: PathView.SnapToItem
    onDragStarted: navigationStarted()
    onCurrentPathChanged: if (dragging || flicking) browsed(currentPath)

    function navigate(step: int) {
        if (count < 2 || !step) return
        navigationStarted()
        if (step > 0) incrementCurrentIndex()
        else decrementCurrentIndex()
        browsed(currentPath)
    }

    path: Path {
        startX: root.width / 2 - root.pathItemCount * (root.tileWidth + 8) / 2
        startY: root.height / 2
        PathLine {
            x: root.width / 2 + root.pathItemCount * (root.tileWidth + 8) / 2
            y: root.height / 2
        }
    }
    delegate: WallpaperResult {
        id: tile
        required property var modelData
        bar: root.bar
        width: root.tileWidth
        height: root.height
        visible: PathView.onPath
        selected: PathView.isCurrentItem
        text: modelData.name
        imageSource: preview.source
        WallpaperThumbnail {
            id: preview
            path: tile.modelData.path
            size: Qt.size(640, 360)
        }
        onClicked: root.chosen(modelData.path)
    }
    WheelHandler {
        onWheel: event => {
            const delta = event.angleDelta.x || event.angleDelta.y
            root.navigate(-delta)
        }
    }
}
