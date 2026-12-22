pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar
import Yasb.Common
import "../../components" as Local

Loader {
    id: root
    required property BarBase ownerBar
    anchors.horizontalCenter: parent.horizontalCenter
    height: 22
    visible: active

    property BackdropPopup panel: null
    property HoverHandler panelHover: null
    readonly property bool panelVisible: panel?.visible ?? false
    property bool hoverOpened: false
    signal panelOpened(BackdropPopup popup)

    onLoaded: {
        // The stock widgets keep their popup in the item's nonvisual resources.
        for (const resource of (item as Item).resources) {
            const popup = resource as BackdropPopup
            if (!popup) continue
            const surface = popup.backdropItem
            const rectangle = surface as Rectangle
            let hoverSurface = surface
            if (rectangle && ownerBar.edge === "left") {
                hoverSurface = nativeStyle.createObject(rectangle, { ownerBar, popup: popup, nativeSurface: rectangle }) ?? surface
            }
            if (hoverSurface) panelHover = popupHover.createObject(hoverSurface, { parent: hoverSurface })
            panel = popup
            break
        }
    }
    onItemChanged: {
        if (item) return
        panel = null
        panelHover = null
    }
    onVisibleChanged: {
        if (visible) return
        panel?.hide()
    }
    onPanelVisibleChanged: {
        if (panelVisible) panelOpened(panel)
        else hoverOpened = false
    }

    Component {
        id: nativeStyle
        NativeStatusSurface {}
    }
    Component {
        id: popupHover
        HoverHandler {}
    }
    HoverHandler {
        id: triggerHover
        enabled: root.panel !== null
    }
    function toggleWidgetPopup(widget: var) { widget.togglePopup() }

    Local.PopupHover {
        popup: root.panel
        enabled: root.visible && root.panel !== null
        triggerHovered: triggerHover.hovered
        panelHovered: root.panelHover?.hovered ?? false
        closeOnLeave: root.hoverOpened
        onOpenRequested: {
            root.hoverOpened = true
            root.toggleWidgetPopup(root.item)
        }
    }
}
