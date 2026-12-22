pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import "../../settings"

ColumnLayout {
    id: root
    required property AudioOutput output
    required property AudioInput input
    signal dismissed()
    signal settingsRequested()
    spacing: 10

    NotificationPane {
        Layout.fillWidth: true
        Layout.fillHeight: true
        onDismissed: root.dismissed()
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Caelestia.divider
    }
    Flickable {
        id: shortcuts
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(quick.implicitHeight, root.height * 0.67)
        contentWidth: width
        contentHeight: quick.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        QuickControls {
            id: quick
            width: shortcuts.width
            output: root.output
            input: root.input
            onDismissed: root.dismissed()
            onSettingsRequested: root.settingsRequested()
        }
    }
}
