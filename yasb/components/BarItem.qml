import QtQuick
import QtQuick.Controls
import Yasb.Bar

Item {
    id: root
    required property BarBase bar
    property string tooltip: ""
    implicitWidth: 32
    implicitHeight: 32

    HoverHandler { id: hover }
    ToolTip.visible: hover.hovered && root.tooltip !== ""
    ToolTip.text: root.tooltip
    ToolTip.delay: 500
}
