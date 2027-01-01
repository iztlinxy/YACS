import QtQuick

BarPopup {
    id: root
    property bool dockToBottom: false
    property bool spanFrame: false
    property bool activateOnOpen: true
    readonly property real dockInset: surface.curve
    readonly property bool hovered: hover.hovered

    side: surface.popupSide
    // BackdropPopup.open infers a side from the anchor. Docked panels overlap the bar by one pixel.
    onSideChanged: if (surface && side !== surface.popupSide) side = surface.popupSide
    width: 300
    height: 240
    backdropItem: surface
    onWidthChanged: if (visible) placePanel()
    onHeightChanged: if (visible) placePanel()
    Component.onCompleted: if (!activateOnOpen) window.flags |= Qt.WindowDoesNotAcceptFocus

    function toggle() {
        if (visible && !closing) close()
        else showPanel()
    }

    function showPanel() {
        placePanel()
        if (visible && !closing) return
        if (activateOnOpen) {
            open()
        } else {
            makeRoom()
            window.show()
        }
    }

    function placePanel() {
        const center = anchor.mapToGlobal(0, anchor.height / 2)
        const position = surface.position(width, height, center.y, 0)
        x = position.x
        y = position.y
    }

    Item {
        anchors.fill: parent
        clip: root.spanFrame
        DockedSurface {
            id: surface
            ownerBar: root.ownerBar
            dockToBottom: root.dockToBottom
            spanFrame: root.spanFrame
            width: parent.width
            height: parent.height
            x: root.spanFrame ? Math.round((1 - root.revealProgress) * width) * (fromLeft ? -1 : 1) : 0
        }
        HoverHandler {
            id: hover
            enabled: root.visible
        }
    }
}
