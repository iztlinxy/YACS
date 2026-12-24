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
    implicitWidth: 284
    padding: 8
    topPadding: header.implicitHeight + 24
    margins: 8
    font.family: Typography.sans
    background: Rectangle {
        radius: 20
        color: Caelestia.low
        border.color: Caelestia.divider

        RowLayout {
            id: header
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 14
                color: Caelestia.high

                Image {
                    id: artwork
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    source: root.appIcon
                    sourceSize: Qt.size(52, 52)
                    fillMode: Image.PreserveAspectFit
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    visible: artwork.status !== Image.Ready
                    text: Symbols.apps
                    font.pixelSize: 24
                    color: Caelestia.muted
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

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
                    text: root.pinned ? "Pinned to launcher" : "Launcher app"
                    elide: Text.ElideRight
                    font.pixelSize: 12
                    color: Caelestia.muted
                }
            }
        }
    }
    MenuItem {
        id: action
        readonly property string description: root.pinned ? "Move back to All apps" : "Keep this app at the top"
        implicitHeight: Math.max(66, labels.implicitHeight + 20)
        leftPadding: 12
        rightPadding: 12
        text: root.pinned ? "Unpin app" : "Pin app"
        enabled: root.appId !== ""
        hoverEnabled: true
        opacity: enabled ? 1 : 0.45
        Accessible.description: description
        onTriggered: root.toggleRequested(root.appId)

        background: Rectangle {
            radius: 14
            color: action.down ? Caelestia.secondaryContainer
                : action.highlighted || action.hovered ? Caelestia.primaryContainer : Caelestia.high
            border.width: action.visualFocus ? 2 : 0
            border.color: Caelestia.primary
            Behavior on color { ColorAnimation { duration: 100 } }
        }
        contentItem: RowLayout {
            spacing: 12

            MaterialIcon {
                Layout.preferredWidth: 26
                text: root.pinned ? Symbols.close : Symbols.push_pin
                font.pixelSize: 22
                color: Caelestia.primary
            }
            ColumnLayout {
                id: labels
                Layout.fillWidth: true
                spacing: 3

                UiText {
                    Layout.fillWidth: true
                    text: action.text
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                }
                UiText {
                    objectName: "pinMenuDescription"
                    Layout.fillWidth: true
                    text: action.description
                    wrapMode: Text.WordWrap
                    font.pixelSize: 12
                    color: Caelestia.muted
                }
            }
        }
    }
}
