pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../components/frame/FrameState" as Shared
import "../../services"
import "../../settings"

Item {
    id: root
    required property Item anchor
    required property color frameColor
    required property string screenName
    readonly property real rightWidth: Shared.FrameState.widths[screenName]?.right ?? Desktop.frameLine
    readonly property var events: NoticeEvents
    implicitWidth: 0
    implicitHeight: 0
    // Removing the host screen can destroy the card without a hover exit.
    Component.onDestruction: if (Notices) Notices.paused = false

    Timer {
        interval: 1000
        running: Notices.enabled && Desktop.noticeTestWindow.running
        repeat: true
        onTriggered: {
            const path = "%LOCALAPPDATA%/YASB/data/IztliDots/notice-test.json"
            if (!FileStore.exists(path)) return
            const raw = FileStore.read(path)
            if (!raw) return
            try {
                const request = JSON.parse(raw.replace(/^\uFEFF/, ""))
                FileStore.write(path, "")
                if (!request || typeof request.title !== "string" || Date.now() - request.time > 30000) return
                Notices.post(request.title, request.body || "", Symbols.notifications)
            } catch (error) {
                // A partially written request can be read on the next tick.
            }
        }
    }

    Window {
        id: banner
        objectName: "noticeWindow"
        transientParent: null
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
            | Qt.WindowDoesNotAcceptFocus | Qt.NoDropShadowWindowHint
        color: "transparent"
        width: Math.max(1, Math.min(card.implicitWidth, root.anchor.Screen.width - 2 * Desktop.frameLine))
        height: card.implicitHeight + card.cornerRadius
        x: root.anchor.Screen.virtualX + root.anchor.Screen.width - width - root.rightWidth + 1
        y: root.anchor.Screen.virtualY + Desktop.frameLine - 1
        visible: !!Notices.current && Notices.enabled && !!root.anchor.Window.window?.visible
        onVisibleChanged: if (!visible) { card.expanded = false; Notices.paused = false }

        NoticeCard {
            id: card
            objectName: "noticeBanner"
            width: banner.width
            height: implicitHeight
            frameColor: root.frameColor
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
