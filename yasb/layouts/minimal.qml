pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar
import "../components/frame" as Frame
import "../components/frame/FrameState" as Shared
import "../modules/controls" as Controls
import "../services" as Services
import "../settings"

Bar {
    id: root
    readonly property color frameColor: theme.bar.background
    color: vertical ? frameColor : "transparent"
    border.width: 0
    radius: 0
    padding: edge === "left" ? Desktop.frameLine : 0
    spacing: edge === "left" ? 6 : 0
    centerSlot.stretch: false
    // Keep the active window at the physical centre even when the footer is taller.
    centerSlot.y: root.vertical ? Math.round((root.height - root.topPadding - root.bottomPadding - root.centerSlot.height) / 2) : 0
    bottomSlot.y: root.vertical ? root.height - root.topPadding - root.bottomPadding - root.bottomSlot.height : 0

    function publishWidth() {
        Shared.FrameState.setWidth(screenName, edge, width)
    }
    Component.onCompleted: {
        publishWidth()
        if (edge === "bottom") Services.WallpaperCatalog.refresh()
    }
    onWidthChanged: publishWidth()

    Loader {
        active: root.edge === "right"
        sourceComponent: Controls.ControlCenter { bar: root }
    }

    Loader {
        active: root.edge === "top" && root.screenName === Desktop.resolveNoticeScreen(Application.screens)
        sourceComponent: Controls.NoticeHost { anchor: root; frameColor: root.frameColor; screenName: root.screenName }
    }

    Loader {
        parent: root.background
        anchors.fill: parent
        active: !root.vertical
        sourceComponent: Frame.FrameCorners { bar: root; ink: root.frameColor }
    }
}
