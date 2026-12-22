import QtQuick
import "../../settings"
import Yasb.Widgets as Builtin

Builtin.Battery {
    id: root
    settings.batteryIcons: Symbols.batteryLevels
    settings.chargingIcons: Symbols.chargingLevels
    settings.label: ""
    settings.alternateLabel: ""
    settings.hideUnsupported: true
    settings.blinkCharging: false
    activeFocusOnTab: shown
    Accessible.role: Accessible.Button
    Accessible.name: `Battery ${info.percent}%`
    Accessible.expanded: panel.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    function togglePopup() { panel.toggle() }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.togglePopup()
    }

    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        title: "Battery"
        heading: title + " · " + root.info.percent + "%"

        Rectangle {
            width: parent.width
            height: 48
            radius: height / 2
            color: root.bar.theme.colors.card

            Text {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                text: root.info.charging ? "Charging" : root.pluggedIn ? "Plugged in" : "On battery"
                color: root.bar.theme.colors.text
                font.family: Typography.sans
                font.variableAxes: Typography.sansAxes
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }
    }
}
