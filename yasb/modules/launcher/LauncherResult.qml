import QtQuick
import "../../settings"
import QtQuick.Controls
import Yasb.Bar

Button {
    id: root
    font.family: Typography.sans
    required property BarBase bar
    required property string title
    required property string description
    property string imageSource: ""
    property string glyph: Symbols.apps
    property bool selected: false
    property bool thumbnail: false
    property string appId: ""
    readonly property bool pinned: appId !== "" && Desktop.pinnedApps.includes(appId)
    readonly property bool canPin: appId !== "" && !pinned
    readonly property bool showIcon: thumbnail || Desktop.enabled("launcherIcons")
    signal contextMenuRequested(real x, real y)
    signal unpinRequested()
    width: ListView.view ? ListView.view.width : implicitWidth
    height: thumbnail ? 88 : 56
    padding: 10
    hoverEnabled: true
    Accessible.name: title + ". " + description + (pinned ? ". Pinned" : "")
    Accessible.description: canPin ? "Right-click to pin" : ""
    TapHandler {
        enabled: root.canPin
        acceptedButtons: Qt.RightButton
        onTapped: eventPoint => root.contextMenuRequested(eventPoint.position.x, eventPoint.position.y)
    }
    Keys.onPressed: event => {
        if (root.canPin && (event.key === Qt.Key_Menu
            || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)))) {
            root.contextMenuRequested(width / 2, height / 2)
            event.accepted = true
        }
    }
    background: Rectangle {
        radius: root.pinned ? 16 : 18
        color: root.selected ? root.bar.theme.colors.selected
            : root.hovered ? root.bar.theme.colors.hover : root.pinned ? Caelestia.low : "transparent"
        border.width: root.visualFocus ? 2 : root.pinned ? 1 : 0
        border.color: root.visualFocus ? Caelestia.primary : Caelestia.divider
    }
    contentItem: Item {
        Item {
            id: artwork
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showIcon
            width: !root.showIcon ? 0 : root.thumbnail ? 108 : 28
            height: root.thumbnail ? 62 : 28
            Image {
                id: picture
                anchors.fill: parent
                source: root.imageSource
                sourceSize: Qt.size(root.thumbnail ? 216 : 56, root.thumbnail ? 124 : 56)
                fillMode: root.thumbnail ? Image.PreserveAspectCrop : Image.PreserveAspectFit
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: picture.status !== Image.Ready
                text: root.glyph
                font.pixelSize: 24
                color: root.bar.theme.colors.text
            }
        }
        Column {
            anchors.left: artwork.right
            anchors.leftMargin: root.showIcon ? 12 : 0
            anchors.right: parent.right
            anchors.rightMargin: pin.visible ? pin.width + 10 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Label {
                font.family: Typography.sans
                width: parent.width
                text: root.title
                textFormat: Text.PlainText
                font.pixelSize: 14
                color: root.bar.theme.colors.text
                elide: Text.ElideRight
            }
            Label {
                font.family: Typography.sans
                width: parent.width
                text: root.pinned ? "Pinned" : root.description
                visible: text !== "" && Desktop.enabled("launcherDescriptions")
                textFormat: Text.PlainText
                font.pixelSize: 12
                color: root.bar.theme.colors.textSecondary
                elide: Text.ElideRight
            }
        }
        ToolButton {
            id: pin
            objectName: "unpinApp"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.pinned
            width: 34
            height: 34
            focusPolicy: Qt.StrongFocus
            hoverEnabled: true
            Accessible.name: "Unpin " + root.title
            Accessible.description: "Remove from pinned apps"
            ToolTip.visible: hovered
            ToolTip.text: "Unpin from launcher"
            ToolTip.delay: 500
            onClicked: root.unpinRequested()

            background: Rectangle {
                radius: 10
                color: pin.down ? Caelestia.secondaryContainer
                    : pin.hovered ? Caelestia.primaryContainer : Qt.alpha(Caelestia.primary, 0.1)
                border.width: pin.visualFocus ? 2 : 0
                border.color: Caelestia.primary
            }
            contentItem: Item {
                MaterialIcon {
                    anchors.centerIn: parent
                    text: Symbols.push_pin
                    font.pixelSize: 18
                    color: Caelestia.primary
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 20
                    height: 1.5
                    radius: height / 2
                    rotation: -45
                    color: Caelestia.primary
                }
            }
        }
    }
}
