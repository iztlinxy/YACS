import QtQml
import Yasb.Common
import "../settings"

QtObject {
    id: root
    required property BackdropPopup popup
    required property bool triggerHovered
    property bool panelHovered: false
    property bool enabled: true
    property bool closeOnLeave: true
    property int openDelay: Desktop.hoverDelay
    property int closeDelay: Desktop.closeDelay
    signal openRequested()

    function cancel() {
        openTimer.stop()
        closeTimer.stop()
    }

    function updateCloseTimer() {
        if (popup?.visible && closeOnLeave && !triggerHovered && !panelHovered) closeTimer.restart()
        else closeTimer.stop()
    }

    onTriggerHoveredChanged: {
        if (triggerHovered && enabled && popup?.closing) popup.open()
        else if (triggerHovered && enabled && popup && !popup.visible) openTimer.restart()
        else openTimer.stop()
        updateCloseTimer()
    }
    onPanelHoveredChanged: updateCloseTimer()
    onCloseOnLeaveChanged: if (!closeOnLeave) closeTimer.stop()
    onEnabledChanged: if (!enabled) openTimer.stop()

    readonly property Connections popupVisibility: Connections {
        target: root.popup
        function onVisibleChanged() {
            if (root.popup?.visible) root.openTimer.stop()
            else root.closeTimer.stop()
        }
    }
    readonly property Timer openTimer: Timer {
        interval: root.openDelay
        onTriggered: if (root.enabled && root.triggerHovered && root.popup && !root.popup.visible) root.openRequested()
    }
    readonly property Timer closeTimer: Timer {
        interval: root.closeDelay
        onTriggered: if (root.closeOnLeave && !root.triggerHovered && !root.panelHovered) root.popup?.close()
    }
}
