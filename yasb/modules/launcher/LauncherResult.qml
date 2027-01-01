pragma ComponentBehavior: Bound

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
    property string iconText: ""
    property var schemeItem: null
    property string glyph: Symbols.apps
    property bool selected: false
    property bool thumbnail: false
    property string appId: ""
    readonly property bool pinned: appId !== "" && Desktop.activePinnedApps.includes(appId)
    readonly property bool showPin: appId !== "" && Desktop.enabled("launcherPinning")
    readonly property bool showIcon: thumbnail || Desktop.enabled("launcherIcons")
    signal pinToggleRequested()
    width: ListView.view ? ListView.view.width : implicitWidth
    height: thumbnail ? 88 : 56
    padding: 10
    rightPadding: showPin ? 4 : 10
    hoverEnabled: true
    Accessible.name: title + ". " + description + (pinned ? ". Pinned" : "")
    Accessible.description: showPin ? "Use the pin button on the right to pin or unpin this app" : ""
    MouseArea {
        anchors.fill: parent
        z: 1
        acceptedButtons: Qt.RightButton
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
            Text {
                anchors.centerIn: parent
                visible: !!root.iconText && picture.status !== Image.Ready
                font.family: "Segoe UI Emoji"
                font.pixelSize: 22
                text: root.iconText
                textFormat: Text.PlainText
                color: root.bar.theme.colors.text
            }
            MaterialIcon {
                anchors.centerIn: parent
                visible: !root.schemeItem && !root.iconText && picture.status !== Image.Ready
                text: root.glyph
                font.pixelSize: 24
                color: root.bar.theme.colors.text
            }
            Loader {
                anchors.fill: parent
                active: !!root.schemeItem
                sourceComponent: SchemeSwatch { entry: root.schemeItem }
            }
        }
        Column {
            anchors.left: artwork.right
            anchors.leftMargin: root.showIcon ? 12 : 0
            anchors.right: parent.right
            anchors.rightMargin: pin.visible ? pin.width + 10 : current.visible ? 30 : 0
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
        MaterialIcon {
            id: current
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.schemeItem?.id === Caelestia.scheme
            text: Symbols.check
            color: Caelestia.primary
            font.pixelSize: 20
        }
        ToolButton {
            id: pin
            objectName: "pinApp"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showPin
            width: 40
            height: 40
            focusPolicy: Qt.StrongFocus
            hoverEnabled: true
            Accessible.name: (root.pinned ? "Unpin " : "Pin ") + root.title
            Accessible.description: root.pinned ? "Remove from pinned apps" : "Keep this app at the top"
            ToolTip.visible: hovered
            ToolTip.text: root.pinned ? "Unpin from launcher" : "Pin to launcher"
            ToolTip.delay: 500
            onClicked: root.pinToggleRequested()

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
                    visible: root.pinned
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
