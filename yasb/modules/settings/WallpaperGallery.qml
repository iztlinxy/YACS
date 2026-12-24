import QtQuick
import "../../components"
import "../../settings"

Item {
    id: root
    signal backRequested()

    ActionTile {
        objectName: "backFromWallpapers"
        width: 36
        height: 36
        iconOnly: true
        text: "Back to Wallpaper & Style"
        glyph: Symbols.arrow_back
        Component.onCompleted: forceActiveFocus()
        onClicked: root.backRequested()
    }
}
