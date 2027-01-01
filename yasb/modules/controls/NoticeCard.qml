pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import "../../components"
import "../../settings"

Item {
    id: root
    required property var notice
    required property color frameColor
    readonly property int cornerRadius: 20
    property bool expanded: false
    property real now: Date.now()
    readonly property bool hovered: hover.hovered
    signal activated()
    signal dismissed()
    implicitWidth: 440
    implicitHeight: content.implicitHeight + 28
    onNoticeChanged: expanded = false

    function age(): string {
        const minutes = Math.max(0, Math.floor((now - (notice?.time ?? now)) / 60000))
        return minutes < 1 ? "now" : minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + " h"
    }
    HoverHandler { id: hover }
    Canvas {
        id: surface
        width: root.width
        height: root.height + root.cornerRadius
        readonly property color ink: root.frameColor
        onInkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d"), w = width, h = root.height, r = root.cornerRadius
            ctx.reset()
            ctx.beginPath()
            ctx.moveTo(0, 0)
            ctx.quadraticCurveTo(r, 0, r, r)
            ctx.lineTo(r, h - r)
            ctx.quadraticCurveTo(r, h, 2 * r, h)
            ctx.lineTo(w - r, h)
            ctx.arc(w - r, h + r, r, -Math.PI / 2, 0)
            ctx.lineTo(w, 0)
            ctx.closePath()
            ctx.fillStyle = ink
            ctx.fill()
        }
    }
    ColumnLayout {
        id: content
        x: 38
        y: 14
        width: Math.max(0, root.width - x - 14)
        spacing: 8
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                color: Caelestia.high
                Image {
                    id: appIcon
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    source: root.notice?.icon ?? ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    visible: appIcon.status !== Image.Ready
                    text: root.notice?.glyph || Symbols.notifications
                    font.pixelSize: 22
                    color: Caelestia.secondary
                }
            }
            T.Button {
                id: bodyButton
                objectName: "noticeBody"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                implicitHeight: body.implicitHeight
                padding: 0
                Accessible.name: (root.notice?.title ?? "") + ". " + (root.notice?.body ?? "")
                Accessible.description: root.notice?.source ?? "YACS"
                hoverEnabled: true
                onClicked: if (root.notice?.origin === "windows") root.activated(); else root.expanded = !root.expanded
                background: Rectangle { radius: 6; color: "transparent"; border.width: bodyButton.visualFocus ? 1 : 0; border.color: Caelestia.primary }
                contentItem: ColumnLayout {
                    id: body
                    spacing: 2
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        UiText {
                            objectName: "noticeTitle"
                            Layout.minimumWidth: 0
                            Layout.maximumWidth: Math.max(0, body.width - ageLabel.implicitWidth - 6)
                            text: root.notice?.title ?? ""
                            textFormat: Text.PlainText
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                            color: Caelestia.text
                            elide: Text.ElideRight
                        }
                        UiText {
                            id: ageLabel
                            text: "· " + root.age()
                            font.pixelSize: 13
                            color: Caelestia.muted
                        }
                        Item { Layout.fillWidth: true }
                    }
                    UiText {
                        objectName: "noticeMessage"
                        Layout.fillWidth: true
                        text: root.notice?.body ?? ""
                        textFormat: Text.PlainText
                        font.pixelSize: 14
                        color: Caelestia.muted
                        wrapMode: root.expanded ? Text.WordWrap : Text.NoWrap
                        maximumLineCount: root.expanded ? 6 : 1
                        elide: Text.ElideRight
                    }
                }
            }
            ActionTile {
                id: expandButton
                objectName: "noticeExpand"
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                text: root.expanded ? "Collapse notification" : "Expand notification"
                glyph: root.expanded ? Symbols.expand_less : Symbols.expand_more
                iconOnly: true
                Accessible.expanded: root.expanded
                onClicked: root.expanded = !root.expanded
                glyphColor: Caelestia.muted
                background: Rectangle {
                    radius: 16
                    color: expandButton.down ? Caelestia.secondaryContainer : expandButton.hovered ? Caelestia.highest : "transparent"
                    border.width: expandButton.visualFocus ? 1 : 0
                    border.color: Caelestia.primary
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            visible: root.expanded
            UiText { Layout.fillWidth: true; text: root.notice?.source ?? "YACS"; textFormat: Text.PlainText; font.pixelSize: 12; color: Caelestia.muted; elide: Text.ElideRight }
            ActionTile {
                objectName: "noticeDismiss"
                Layout.preferredWidth: 32
                Layout.preferredHeight: 28
                text: "Dismiss notification"
                glyph: Symbols.close
                iconOnly: true
                onClicked: root.dismissed()
            }
        }
    }
}
