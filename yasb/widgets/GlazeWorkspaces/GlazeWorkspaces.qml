pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Controls.Basic
import Yasb.Bar
import "../../services" as Services

Item {
    id: root
    required property BarBase bar
    readonly property color capsuleColor: bar.theme.colors.card
    readonly property color activeColor: bar.theme.colors.accent
    readonly property color iconColor: bar.theme.colors.text
    readonly property color activeIconColor: bar.theme.colors.textOnAccent
    readonly property color emptyColor: bar.theme.colors.textTertiary
    implicitWidth: 28
    readonly property Bar frame: bar as Bar
    readonly property var entries: Services.WorkspaceCatalog.workspaces ?? []
    readonly property real available: bar.height - bar.topPadding - bar.bottomPadding
        - (frame?.bottomSlot.contentLength ?? 0) - 28 - 3 * bar.spacing
    implicitHeight: Math.max(34, Math.min(desktops.implicitHeight + 12, Math.floor(bar.height * 0.36), available))

    function revealFocused() {
        const index = entries.findIndex(item => item.focused)
        if (index < 0) return
        const item = workspaceButtons.itemAt(index)
        if (!item) return
        const bottom = item.y + Math.min(item.height, viewport.height)
        const limit = Math.max(0, viewport.contentHeight - viewport.height)
        if (item.y < viewport.contentY) viewport.contentY = Math.min(limit, item.y)
        else if (bottom > viewport.contentY + viewport.height)
            viewport.contentY = Math.min(limit, bottom - viewport.height)
    }
    onHeightChanged: Qt.callLater(revealFocused)

    Connections {
        target: Services.WorkspaceCatalog
        function onWorkspacesChanged() { Qt.callLater(root.revealFocused) }
    }
    Rectangle {
        id: capsule
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(28, parent.width)
        height: parent.height
        radius: width / 2
        color: root.capsuleColor
    }
    Flickable {
        id: viewport
        anchors.fill: capsule
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        contentWidth: width
        contentHeight: desktops.implicitHeight
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        Column {
            id: desktops
            width: viewport.width
            spacing: 4
            Repeater {
                id: workspaceButtons
                model: root.entries
                delegate: Button {
                    id: workspace
                    required property var modelData
                    readonly property bool current: modelData.focused
                    readonly property bool populated: modelData.windowCount > 0
                    readonly property var appIcons: modelData.icons ?? []
                    readonly property string windowCountText: modelData.windowCount === 1 ? "1 window"
                        : modelData.windowCount + " windows"
                    readonly property color foreground: current ? root.activeIconColor : root.iconColor
                    readonly property color surface: current ? root.activeColor
                        : hovered ? Qt.alpha(root.iconColor, 0.12) : "transparent"
                    width: viewport.width
                    height: workspaceIcons.implicitHeight + topPadding + bottomPadding
                    padding: 0
                    topPadding: 5
                    bottomPadding: 5
                    enabled: Services.WorkspaceCatalog.connected
                    hoverEnabled: true
                    Accessible.name: (modelData.displayName || "Workspace " + modelData.name) + ", " + windowCountText
                    Accessible.selected: current
                    onActiveFocusChanged: {
                        if (activeFocus) viewport.contentY = Math.min(y, Math.max(0, viewport.contentHeight - viewport.height))
                    }
                    onClicked: Services.WorkspaceCatalog.activateWorkspace(modelData.name)
                    background: Rectangle {
                        anchors.centerIn: parent
                        width: 24
                        height: parent.height
                        radius: width / 2
                        color: workspace.surface
                        border.width: workspace.visualFocus ? 1 : 0
                        border.color: workspace.foreground
                    }
                    contentItem: Column {
                        id: workspaceIcons
                        spacing: 4
                        WorkspaceMark {
                            anchors.horizontalCenter: parent.horizontalCenter
                            ink: workspace.current || workspace.populated || workspace.modelData.displayed
                                || workspace.hovered || workspace.visualFocus ? workspace.foreground : root.emptyColor
                        }
                        Repeater {
                            model: workspace.appIcons
                            delegate: WorkspaceAppIcon {
                                required property var modelData
                                imageSource: modelData.source || ""
                                ink: workspace.foreground
                            }
                        }
                        WorkspaceAppIcon {
                            visible: workspace.populated && workspace.appIcons.length === 0
                            ink: workspace.foreground
                        }
                    }
                }
            }
        }
    }
    WorkspaceMark {
        anchors.centerIn: parent
        ink: root.emptyColor
        visible: !Services.WorkspaceCatalog.connected && root.entries.length === 0
        Accessible.name: "GlazeWM disconnected"
    }
    WheelHandler {
        enabled: Services.WorkspaceCatalog.connected
        onWheel: event => {
            if (event.angleDelta.y !== 0) {
                Services.WorkspaceCatalog.step(event.angleDelta.y > 0 ? -1 : 1)
                event.accepted = true
            }
        }
    }

    component WorkspaceMark: Canvas {
        id: mark
        required property color ink
        width: 14
        height: 14
        onInkChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            const center = width / 2
            const mouth = Math.PI / 5
            ctx.reset()
            ctx.fillStyle = ink
            ctx.beginPath()
            ctx.moveTo(center, center)
            ctx.arc(center, center, center - 1, mouth, 2 * Math.PI - mouth)
            ctx.closePath()
            ctx.fill()
            ctx.globalCompositeOperation = "destination-out"
            ctx.beginPath()
            ctx.arc(center + 0.5, center - 2.7, 0.85, 0, 2 * Math.PI)
            ctx.fill()
        }
    }

    component WorkspaceAppIcon: Item {
        id: app
        required property color ink
        property url imageSource
        width: 14
        height: 14
        anchors.horizontalCenter: parent?.horizontalCenter
        Image {
            id: artwork
            anchors.fill: parent
            source: app.imageSource
            sourceSize: Qt.size(28, 28)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        MaterialIcon {
            anchors.fill: parent
            visible: artwork.status !== Image.Ready
            text: Symbols.desktop_windows
            font.pixelSize: 14
            color: app.ink
        }
    }
}
