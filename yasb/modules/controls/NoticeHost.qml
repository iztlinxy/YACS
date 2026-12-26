pragma ComponentBehavior: Bound

import QtQuick
import "../../services"
import "../../settings"

Item {
    id: root
    required property Item anchor
    readonly property var events: NoticeEvents
    implicitWidth: 0
    implicitHeight: 0

    Window {
        id: banner
        objectName: "noticeWindow"
        transientParent: null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
        color: "transparent"
        width: Math.max(1, Math.min(500, root.anchor.Screen.width - 2 * Desktop.frameLine))
        height: card.implicitHeight + 1
        x: root.anchor.Screen.virtualX + root.anchor.Screen.width - width - Desktop.frameLine
        y: root.anchor.Screen.virtualY + Desktop.frameLine - 1
        visible: !!Notices.current && Notices.enabled && !!root.anchor.Window.window?.visible
        onVisibleChanged: if (!visible) { card.expanded = false; Notices.paused = false }

        NoticeCard {
            id: card
            objectName: "noticeBanner"
            width: banner.width
            height: implicitHeight
            notice: Notices.current
            onActivated: root.events.activate(Notices.current)
            onDismissed: Notices.dismiss()
            onHoveredChanged: Notices.paused = banner.visible && (hovered || expanded)
            onExpandedChanged: Notices.paused = banner.visible && (hovered || expanded)
            opacity: banner.visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
        Timer { interval: 30000; running: banner.visible; repeat: true; onTriggered: card.now = Date.now() }
        Connections {
            target: Notices
            function onCurrentChanged() { card.now = Date.now() }
        }
    }
}
