import QtQuick
import "../../settings"
import "../../components" as Local

Local.SidePanel {
    id: root
    default property alias panelContent: panelBody.data
    property string heading: title
    readonly property int padding: 16

    dockToBottom: true
    height: panelColumn.implicitHeight + 2 * (padding + dockInset)
    enter: Local.PanelTransition { target: root; entering: true }
    exit: Local.PanelTransition { target: root; entering: false }

    readonly property Column contentLayer: Column {
        id: panelColumn
        parent: root.backdropItem
        x: root.padding
        y: root.padding + root.dockInset
        width: parent.width - 2 * root.padding - root.dockInset
        spacing: 8

        Binding { target: root.backdropItem; property: "opacity"; value: root.revealProgress }
        Binding { target: root.backdropItem; property: "scale"; value: 0.94 + 0.06 * root.revealProgress }
        Binding {
            target: root.backdropItem
            property: "transformOrigin"
            value: root.dockToBottom ? Item.BottomLeft : Item.Left
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.heading
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Typography.sans
            font.pixelSize: 14
            font.variableAxes: Typography.sansAxes
            color: root.theme.colors.text
        }
        Column {
            id: panelBody
            width: parent.width
            spacing: panelColumn.spacing
        }
    }
}
