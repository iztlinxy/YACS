pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Controls
import Yasb
import Yasb.Bar
import "../../components" as Local

Button {
    id: root
    font.family: Typography.sans
    required property BarBase bar
    readonly property Bar frame: bar as Bar
    readonly property real titleBudget: frame ? Math.max(0, bar.height - bar.topPadding - bar.bottomPadding
        - 2 * Math.max(frame.topSlot.contentLength, frame.bottomSlot.contentLength) - 24) : bar.height * 0.22
    readonly property bool shown: tracker.hasWindow && titleBudget >= 56
    implicitWidth: 32
    implicitHeight: shown ? Math.min(240, titleBudget) : 0
    visible: shown
    enabled: shown
    padding: 0
    hoverEnabled: true
    Accessible.name: "Active window: " + tracker.text
    Accessible.expanded: panel.visible
    onClicked: panel.visible ? panel.close() : showPreview()
    onShownChanged: if (!shown) panel.hide()

    ActiveWindowTracker {
        id: tracker
        screenName: root.bar.screenName
        monitorExclusive: false
        maxLength: 0
    }
    component WindowActions: Item { readonly property WindowList windows: WindowList {} }
    Loader {
        id: windowActions
        active: panel.visible
        sourceComponent: WindowActions {}
    }
    function showPreview() {
        if (!shown || panel.visible || !root.Window.window?.visible) return
        previewHover.cancel()
        const origin = root.mapToItem(root.bar, 0, 0)
        pointerBridge.width = Math.max(root.width, root.bar.width - origin.x + 1)
        panel.showPanel()
    }
    function activateWindow() {
        const hwnd = tracker.window.hwnd
        const actions = windowActions.item as WindowActions
        if (hwnd && actions) actions.windows.switchTo(hwnd)
        panel.close()
    }
    Local.PopupHover {
        id: previewHover
        popup: panel
        enabled: root.Window.window?.visible ?? false
        triggerHovered: root.hovered
        panelHovered: panel.hovered || bridgeHover.hovered
        closeDelay: 250
        onOpenRequested: root.showPreview()
    }
    Item {
        id: pointerBridge
        visible: panel.visible
        width: root.width; height: root.height
        HoverHandler { id: bridgeHover }
    }
    background: Rectangle {
        radius: 12
        color: root.hovered || root.visualFocus ? Qt.alpha(root.bar.theme.colors.text, 0.09) : "transparent"
    }
    contentItem: Item {
        Image {
            id: appIcon
            anchors.horizontalCenter: parent.horizontalCenter
            y: 4; width: 16; height: 16
            source: tracker.icon
            sourceSize: Qt.size(32, 32)
            asynchronous: true
        }
        MaterialIcon {
            anchors.centerIn: appIcon
            visible: appIcon.status !== Image.Ready
            text: Symbols.web_asset
            font.pixelSize: 16
            color: root.bar.theme.colors.text
        }
        Item {
            y: 28; width: parent.width; height: Math.max(0, parent.height - y)
            Text {
                anchors.centerIn: parent
                width: parent.height; height: parent.width
                rotation: 90
                text: tracker.text
                textFormat: Text.PlainText
                font: root.bar.theme.bar.font
                color: root.bar.theme.colors.text
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
    Local.SidePanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        activateOnOpen: false
        pinned: true
        title: "Active window preview"
        width: Math.min(380, root.Screen.width - root.bar.width - 16)
        height: panelBody.implicitHeight + 24 + 2 * dockInset

        Column {
            id: panelBody
            x: 12; y: panel.dockInset + 12
            width: panel.width - 24
            spacing: 12
            Button {
                font.family: Typography.sans
                width: parent.width; height: 44; padding: 0
                Accessible.name: "Activate " + tracker.text
                onClicked: root.activateWindow()
                background: Item {}
                contentItem: Item {
                    Image {
                        y: 6; width: 32; height: 32
                        source: tracker.icon
                        sourceSize: Qt.size(64, 64)
                        asynchronous: true
                    }
                    Column {
                        x: 44; width: parent.width - 68
                        UiText {
                            width: parent.width
                            text: tracker.text
                            textFormat: Text.PlainText
                            font.pixelSize: 14
                            color: root.bar.theme.colors.text
                            elide: Text.ElideRight
                        }
                        UiText {
                            width: parent.width
                            text: tracker.window.app_name || tracker.window.process?.name || ""
                            textFormat: Text.PlainText
                            font.pixelSize: 12
                            color: Qt.alpha(root.bar.theme.colors.text, 0.7)
                            elide: Text.ElideRight
                        }
                    }
                    MaterialIcon {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: Symbols.chevron_right
                        font.pixelSize: 24
                        color: root.bar.theme.colors.text
                    }
                }
            }
            Rectangle {
                width: parent.width; height: Math.round(width * 9 / 16)
                radius: 6; color: root.bar.theme.colors.card
                Loader {
                    anchors.fill: parent
                    anchors.margins: 3
                    active: panel.visible && tracker.hasWindow
                    sourceComponent: WindowThumbnail { hwnd: tracker.window.hwnd || 0 }
                }
                TapHandler { onTapped: root.activateWindow() }
            }
        }
    }
}
