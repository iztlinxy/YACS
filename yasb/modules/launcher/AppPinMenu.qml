import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

Menu {
    id: root
    property string appId: ""
    property string appTitle: ""
    property string appIcon: ""
    readonly property bool pinned: Desktop.pinnedApps.includes(appId)
    signal toggleRequested(string appId)

    popupType: Popup.Item
    implicitWidth: 268
    padding: 8
    topPadding: header.implicitHeight + 28
    margins: 8
    font.family: Typography.sans
    background: Rectangle {
        radius: 18
        color: Caelestia.low
        border.color: Qt.alpha(Caelestia.outline, 0.3)

        RowLayout {
            id: header
            x: 16
            y: 12
            width: parent.width - 32
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 12
                color: Qt.alpha(Caelestia.primary, 0.1)

                Image {
                    id: artwork
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    source: root.appIcon
                    sourceSize: Qt.size(52, 52)
                    fillMode: Image.PreserveAspectFit
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    visible: artwork.status !== Image.Ready
                    text: Symbols.apps
                    font.pixelSize: 22
                    color: Caelestia.muted
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                UiText {
                    objectName: "pinMenuAppTitle"
                    Layout.fillWidth: true
                    text: root.appTitle || "Application"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
                UiText {
                    Layout.fillWidth: true
                    text: root.pinned ? "Pinned" : "Not pinned"
                    elide: Text.ElideRight
                    font.pixelSize: 11
                    color: Caelestia.muted
                }
            }
        }
        Rectangle {
            x: 16
            y: header.y + header.height + 10
            width: parent.width - 32
            height: 1
            color: Qt.alpha(Caelestia.divider, 0.65)
        }
    }
    MenuItem {
        id: action
        readonly property string description: root.pinned ? "Move back to All apps" : "Keep this app at the top"
        implicitHeight: 44
        leftPadding: 10
        rightPadding: 10
        text: root.pinned ? "Unpin from launcher" : "Pin to launcher"
        enabled: root.appId !== ""
        hoverEnabled: true
        opacity: enabled ? 1 : 0.45
        Accessible.description: description
        onTriggered: root.toggleRequested(root.appId)

        background: Rectangle {
            radius: 10
            color: action.down ? Qt.alpha(Caelestia.primary, 0.18)
                : action.highlighted || action.hovered ? Qt.alpha(Caelestia.primary, 0.1) : "transparent"
            border.width: action.visualFocus ? 2 : 0
            border.color: Caelestia.primary
            Behavior on color { ColorAnimation { duration: 100 } }
        }
        contentItem: RowLayout {
            spacing: 10

            Item {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22

                MaterialIcon {
                    anchors.centerIn: parent
                    text: Symbols.push_pin
                    font.pixelSize: 20
                    color: root.pinned ? Caelestia.muted : Caelestia.primary
                }
                Rectangle {
                    anchors.centerIn: parent
                    visible: root.pinned
                    width: 22
                    height: 1.5
                    radius: height / 2
                    rotation: -45
                    color: Caelestia.muted
                }
            }
            UiText {
                Layout.fillWidth: true
                text: action.text
                elide: Text.ElideRight
                font.pixelSize: 13
                font.weight: Font.Medium
                color: Caelestia.text
            }
        }
    }
}
