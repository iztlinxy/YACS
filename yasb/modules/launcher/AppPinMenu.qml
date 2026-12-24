import QtQuick
import QtQuick.Controls
import Yasb.Bar
import "../../settings"

Menu {
    id: root
    required property BarBase bar
    property string appId: ""
    signal toggleRequested(string appId)

    popupType: Popup.Item
    font.family: Typography.sans
    palette.text: bar.theme.colors.text
    background: Rectangle {
        implicitWidth: 180
        radius: 12
        color: root.bar.theme.colors.card
        border.color: root.bar.theme.colors.textSecondary
    }
    MenuItem {
        text: Desktop.pinnedApps.includes(root.appId) ? "Unpin app" : "Pin app"
        enabled: root.appId !== ""
        onTriggered: root.toggleRequested(root.appId)
    }
}
