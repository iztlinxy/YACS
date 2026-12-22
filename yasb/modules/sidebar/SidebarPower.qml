pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Yasb.Bar
import "../../settings"

T.Button {
    id: root
    required property BarBase bar
    implicitHeight: 28
    implicitWidth: 28
    hoverEnabled: true
    Accessible.name: "Session and power"
    Accessible.expanded: panel.visible
    onClicked: panel.toggle()
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    background: Rectangle {
        radius: 14
        color: root.hovered || root.visualFocus || panel.visible ? Caelestia.primaryContainer : "transparent"
    }
    contentItem: MaterialIcon {
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Symbols.power_settings_new
        font.pixelSize: 18
        color: Caelestia.primary
    }
    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        title: "Session"
        heading: actions.pending ? actions.pending.label + "?" : title
        width: 324
        onVisibleChanged: if (!visible) actions.pending = null
        SessionMenu {
            id: actions
            width: parent.width
            onDismissed: panel.close()
        }
    }
}
