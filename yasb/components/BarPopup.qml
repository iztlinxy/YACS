import QtQuick
import Yasb.Bar
import Yasb.Common

BackdropPopup {
    id: root
    required property BarBase ownerBar
    property bool trackBar: true
    property real revealProgress: 0

    // A bar geometry change can hide the window without playing its exit.
    property Connections motionVisibility: Connections {
        target: root
        function onVisibleChanged() {
            if (!root.visible) {
                root.enter?.stop()
                root.exit?.stop()
                root.revealProgress = 0
            }
        }
    }

    theme: ownerBar.theme
    font: theme.bar.font
    Component.onDestruction: hide()

    property Connections barGeometry: Connections {
        target: root.ownerBar.Window.window
        enabled: root.trackBar
        function onVisibleChanged() { if (!root.ownerBar.Window.window?.visible) root.hide() }
        function onXChanged() { root.hide() }
        function onYChanged() { root.hide() }
    }
}
