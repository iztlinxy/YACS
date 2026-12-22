pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Effects
import Yasb

Rectangle {
    id: root
    User { id: user }
    PowerSession { id: session; Component.onCompleted: refresh() }

    function uptime(seconds) {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const mins = Math.floor(seconds % 3600 / 60)
        return days ? days + " d " + hours + " h" : (hours ? hours + " h " : "") + mins + " min"
    }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: session.refresh() }
    width: 313; height: 121; radius: 30
    color: Caelestia.card
    Rectangle {
        x: 38; y: 15
        width: 91; height: 91; radius: 46
        color: Caelestia.high
        MaterialIcon {
            anchors.centerIn: parent
            visible: userPicture.status !== Image.Ready
            text: Symbols.person
            font.pixelSize: 35
            color: Caelestia.muted
        }
        Item {
            anchors.fill: parent
            visible: userPicture.status === Image.Ready
            layer.enabled: visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: avatarMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1
            }
            Image {
                id: userPicture
                anchors.fill: parent
                source: user.picture
                sourceSize: Qt.size(width * 2, height * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Rectangle {
                id: avatarMask
                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }
        }
        Rectangle {
            x: -19
            width: 42; height: 42; radius: 17
            color: Caelestia.primary
            rotation: -12
            Grid {
                anchors.centerIn: parent
                rotation: 12
                columns: 2
                spacing: 2
                Repeater {
                    model: 4
                    Rectangle { width: 9; height: 9; color: Caelestia.primaryInk }
                }
            }
        }
    }
    Rectangle {
        x: 139; y: 19
        width: Math.min(158, username.implicitWidth + 46)
        height: 34; radius: 17
        color: Caelestia.high
        MaterialIcon {
            x: 11; anchors.verticalCenter: parent.verticalCenter
            text: Symbols.desktop_windows
            font.pixelSize: 14
            color: Caelestia.primary
        }
        UiText {
            id: username
            x: 31; width: parent.width - 42
            anchors.verticalCenter: parent.verticalCenter
            text: user.name || Environment.value("USERNAME") || "Windows"
            textFormat: Text.PlainText
            font.pixelSize: 15
            font.italic: true
            color: Caelestia.text
            elide: Text.ElideRight
        }
    }
    Rectangle {
        x: 102; y: 77
        width: 42; height: 31; radius: 14
        color: Caelestia.primary
        MaterialIcon {
            anchors.centerIn: parent
            text: Symbols.schedule
            font.pixelSize: 16
            color: Caelestia.primaryInk
        }
    }
    UiText {
        x: 151; y: 81; width: 152
        text: "Uptime " + root.uptime(session.uptime)
        elide: Text.ElideRight
        font.pixelSize: 15
        color: Caelestia.muted
    }
}
