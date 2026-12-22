pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import "../../settings"

Grid {
    id: root
    columns: 2
    spacing: 8
    Repeater {
        model: [
            { id: "wallpaper", name: "Wallpaper", ink: Caelestia.wallpaperPrimary },
            { id: "rose", name: "Rose", ink: Caelestia.rose },
            { id: "peach", name: "Peach", ink: Caelestia.tertiary },
            { id: "sage", name: "Sage", ink: Caelestia.success }
        ]
        delegate: T.Button {
            id: option
            required property var modelData
            width: Math.max(1, (root.width - root.spacing) / root.columns)
            height: 46
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.name: modelData.id === "wallpaper" ? "Follow wallpaper colours" : modelData.name + " accent"
            Accessible.selected: Caelestia.accent === modelData.id
            onClicked: Desktop.save(Object.assign({}, Desktop.overrides, { accent: modelData.id }))
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            background: Rectangle {
                radius: 22
                color: option.modelData.ink
                border.width: option.Accessible.selected ? 4 : option.hovered || option.visualFocus ? 2 : 0
                border.color: option.Accessible.selected ? Caelestia.text : Caelestia.outline
            }
            contentItem: UiText {
                text: option.modelData.name
                color: Caelestia.surface
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }
    }
}
