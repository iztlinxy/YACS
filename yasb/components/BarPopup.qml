import QtQuick
import Yasb.Bar
import Yasb.Common

BackdropPopup {
    id: root
    required property BarBase ownerBar
    property bool trackBar: true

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
