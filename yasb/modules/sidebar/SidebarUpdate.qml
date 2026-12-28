import QtQuick
import QtQuick.Controls.Basic
import Yasb.Bar
import "../../settings"
import "../../services" as Services

Button {
    id: root
    required property BarBase bar
    implicitWidth: 24
    implicitHeight: 22
    padding: 0
    hoverEnabled: true
    Accessible.name: "YACS " + Services.YacsUpdates.latestVersion + " is available. Open Updates."
    ToolTip.visible: hovered
    ToolTip.text: Accessible.name
    ToolTip.delay: 500
    onClicked: Desktop.openSettingsPage(bar.screenName, "Updates")
    background: Rectangle {
        radius: 11
        color: root.hovered || root.visualFocus ? Caelestia.primaryContainer : "transparent"
    }
    contentItem: MaterialIcon {
        text: Symbols.system_update_alt
        font.pixelSize: 17
        color: Caelestia.primary
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
