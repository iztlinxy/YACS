import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

Menu {
    id: root
    property string appId: ""
    readonly property bool pinned: Desktop.pinnedApps.includes(appId)
    signal toggleRequested(string appId)

    popupType: Popup.Item
    implicitWidth: 132
    padding: 6
    margins: 8
    font.family: Typography.sans
    onPinnedChanged: if (pinned) close()
    background: Rectangle {
        radius: 14
        color: Caelestia.low
        border.color: Qt.alpha(Caelestia.outline, 0.3)
    }
    MenuItem {
        id: action
        implicitHeight: 44
        leftPadding: 10
        rightPadding: 10
        text: "Pin"
        enabled: root.appId !== "" && !root.pinned
        hoverEnabled: true
        opacity: root.appId !== "" ? 1 : 0.45
        Accessible.description: "Keep this app at the top"
        onTriggered: if (!root.pinned) root.toggleRequested(root.appId)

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
                    color: Caelestia.primary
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
