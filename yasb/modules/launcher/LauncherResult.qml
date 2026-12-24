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
    readonly property bool showIcon: thumbnail || Desktop.enabled("launcherIcons")
    width: ListView.view ? ListView.view.width : implicitWidth
    height: thumbnail ? 88 : 56
    padding: 10
    hoverEnabled: true
    Accessible.name: title + ". " + description
    background: Rectangle {
        radius: 18
        color: root.selected ? root.bar.theme.colors.selected
            : root.hovered ? root.bar.theme.colors.hover : "transparent"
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
                text: root.description
                visible: text !== "" && Desktop.enabled("launcherDescriptions")
                textFormat: Text.PlainText
                font.pixelSize: 12
                color: root.bar.theme.colors.textSecondary
                elide: Text.ElideRight
            }
        }
    }
}
