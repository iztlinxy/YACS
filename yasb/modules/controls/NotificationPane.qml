pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../components"
import "../../settings"

Rectangle {
    id: root
    signal dismissed()
    property string expandedApp: ""
    property real now: Date.now()
    readonly property var groups: {
        const byApp = new Map()
        for (const notification of center.notifications) {
            const key = `${notification.appId}\u001f${notification.appName}`
            if (!byApp.has(key)) byApp.set(key, { key, name: notification.appName || "Windows", icon: notification.icon, items: [] })
            byApp.get(key).items.push(notification)
        }
        return Array.from(byApp.values())
    }

    radius: 20
    color: Caelestia.low

    function age(timestamp: real): string {
        const minutes = Math.max(0, Math.floor((now - timestamp) / 60000))
        if (minutes < 1) return "Now"
        if (minutes < 60) return `${minutes} min`
        if (minutes < 1440) return `${Math.floor(minutes / 60)} h`
        return `${Math.floor(minutes / 1440)} d`
    }

    NotificationCenter { id: center }
    Component.onCompleted: center.refresh()
    Timer { interval: 30000; running: root.visible; repeat: true; onTriggered: root.now = Date.now() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        UiText {
            Layout.fillWidth: true
            text: center.count === 1 ? "1 notification" : `${center.count} notifications`
            color: Caelestia.muted
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        ListView {
            id: notifications
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.groups
            spacing: 6
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            UiText {
                anchors.centerIn: parent
                visible: notifications.count === 0
                text: center.allowed ? "No notifications" : "Notifications unavailable"
                color: Caelestia.muted
                font.pixelSize: 13
            }

            delegate: Rectangle {
                id: group
                required property var modelData
                readonly property bool expanded: root.expandedApp === modelData.key
                width: notifications.width
                height: groupRow.implicitHeight + 16
                radius: 14
                color: Caelestia.card

                RowLayout {
                    id: groupRow
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 17
                        color: Caelestia.high
                        Image {
                            id: groupIcon
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            source: group.modelData.icon ?? ""
                            fillMode: Image.PreserveAspectFit
                        }
                        MaterialIcon {
                            anchors.centerIn: parent
                            visible: groupIcon.status !== Image.Ready
                            text: Symbols.notifications
                            color: Caelestia.muted
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            UiText {
                                Layout.fillWidth: true
                                text: group.modelData.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Caelestia.text
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            UiText {
                                text: root.age(group.modelData.items[0].time)
                                color: Caelestia.muted
                                font.pixelSize: 12
                            }
                            Button {
                                id: expandGroup
                                font.family: Typography.sans
                                visible: group.modelData.items.length > 1
                                text: String(group.modelData.items.length)
                                implicitHeight: 22
                                leftPadding: 6
                                rightPadding: 6
                                Accessible.name: group.expanded ? "Collapse notifications" : "Expand notifications"
                                Accessible.expanded: group.expanded
                                onClicked: root.expandedApp = group.expanded ? "" : group.modelData.key
                                background: Rectangle {
                                    radius: 11
                                    color: expandGroup.hovered ? Caelestia.highest : Caelestia.high
                                    border.width: expandGroup.visualFocus ? 1 : 0
                                    border.color: Caelestia.primary
                                }
                                contentItem: Row {
                                    spacing: 2
                                    UiText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: expandGroup.text
                                        color: Caelestia.text
                                        font.pixelSize: 12
                                    }
                                    MaterialIcon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: group.expanded ? Symbols.expand_less : Symbols.expand_more
                                        color: Caelestia.text
                                        font.pixelSize: 16
                                    }
                                }
                            }
                        }
                        Repeater {
                            model: group.expanded ? group.modelData.items : group.modelData.items.slice(0, 3)
                            delegate: ItemDelegate {
                                id: notice
                                font.family: Typography.sans
                                required property var modelData
                                Layout.fillWidth: true
                                padding: 2
                                implicitHeight: Math.max(20, contentItem.implicitHeight + 2 * padding)
                                text: [modelData.title, modelData.body].filter(Boolean).join(" · ").replace(/\s+/g, " ") || "Notification"
                                background: Rectangle {
                                    radius: 6
                                    color: notice.hovered || notice.visualFocus ? Caelestia.highest : "transparent"
                                }
                                contentItem: UiText {
                                    text: notice.text
                                    textFormat: Text.PlainText
                                    wrapMode: group.expanded ? Text.WordWrap : Text.NoWrap
                                    elide: group.expanded ? Text.ElideNone : Text.ElideRight
                                    color: Caelestia.muted
                                    font.pixelSize: 12
                                }
                                onClicked: {
                                    center.activate(modelData.id)
                                    root.dismissed()
                                }
                            }
                        }
                    }
                }
            }
        }

        ActionTile {
            id: clearButton
            Layout.alignment: Qt.AlignRight
            implicitWidth: 42
            implicitHeight: 42
            visible: center.allowed && center.count > 0
            iconOnly: true
            text: "Clear all notifications"
            glyph: Symbols.delete_sweep
            selected: true
            glyphColor: Caelestia.primaryInk
            onClicked: center.clearAll()
            background: Rectangle {
                radius: 14
                color: !clearButton.hovered ? Caelestia.primary
                    : Caelestia.adaptive ? Qt.darker(Caelestia.primary, 1.1) : Caelestia.secondary
                border.width: clearButton.visualFocus ? 1 : 0
                border.color: Caelestia.primaryInk
            }
        }
    }
}
