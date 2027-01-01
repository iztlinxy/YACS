pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Yasb.Bar
import "../../settings"

Button {
    id: root
    required property BarBase bar
    property bool selected: false
    property url imageSource

    implicitWidth: 300
    implicitHeight: 224
    padding: 8
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    scale: selected || hovered ? 1 : 0.86
    z: selected || hovered ? 1 : 0
    Accessible.name: text

    Behavior on scale { NumberAnimation { duration: Desktop.feedbackMs; easing.type: Easing.OutCubic } }

    background: Rectangle {
        radius: 16
        color: root.selected ? root.bar.theme.colors.selected
            : root.hovered ? root.bar.theme.colors.hover : "transparent"
    }
    contentItem: Item {
        Column {
            anchors.centerIn: parent
            width: parent.width
            spacing: 8

            Item {
                width: parent.width
                height: width * 9 / 16
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: imageMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
                Rectangle {
                    anchors.fill: parent
                    color: root.bar.theme.colors.hover
                }
                Image {
                    id: picture
                    anchors.fill: parent
                    source: root.imageSource
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    visible: picture.status !== Image.Ready
                    text: Symbols.wallpaper
                    font.pixelSize: 36
                    color: root.bar.theme.colors.text
                }
                Rectangle {
                    id: imageMask
                    anchors.fill: parent
                    radius: 12
                    visible: false
                    layer.enabled: true
                }
            }
            Label {
                width: parent.width
                text: root.text
                textFormat: Text.PlainText
                color: root.bar.theme.colors.text
                font.family: Typography.sans
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }
    }
}
