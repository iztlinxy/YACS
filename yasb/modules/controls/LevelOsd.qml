import QtQuick
import "../../settings"

// A passive window so a volume key never takes focus from the current application.
Window {
    id: root
    required property Item trigger
    property string glyph: ""
    property string caption: ""
    property int percent: 0
    property bool muted: false
    property bool suppressed: false
    width: 240
    height: 66
    x: trigger.Screen.virtualX + trigger.Screen.width - width - 26
    y: trigger.Screen.virtualY + Math.round((trigger.Screen.height - height) / 2)
    color: "transparent"
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
        | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput | Qt.NoDropShadowWindowHint
    visible: timeout.running && !suppressed && Desktop.enabled("osd") && !!trigger.Window.window?.visible

    function announce(label: string, icon: string, level: int, silent: bool) {
        if (suppressed || !Desktop.enabled("osd") || !trigger.Window.window?.visible) return
        caption = label
        glyph = icon
        percent = Math.min(100, Math.max(0, level))
        muted = silent
        timeout.restart()
    }

    onSuppressedChanged: if (suppressed) timeout.stop()
    Timer { id: timeout; interval: Desktop.osdDuration }
    Rectangle {
        anchors.fill: parent
        color: Caelestia.low
        radius: 22
        border.color: Caelestia.divider
        MaterialIcon {
            x: 16; y: 13
            text: root.glyph
            font.pixelSize: 17
            color: root.muted ? Caelestia.error : Caelestia.primary
        }
        UiText {
            x: 44; y: 12
            text: root.caption
            color: Caelestia.text
            font.pixelSize: 14
        }
        UiText {
            anchors.right: parent.right
            anchors.rightMargin: 17
            y: 12
            text: root.muted ? "Muted" : root.percent + " %"
            color: Caelestia.muted
            font.pixelSize: 14
        }
        Rectangle {
            x: 17; y: 42
            width: parent.width - 34; height: 8; radius: 4
            color: Caelestia.highest
            Rectangle {
                width: parent.width * root.percent / 100
                height: parent.height; radius: 4
                color: root.muted ? Caelestia.outline : Caelestia.primary
            }
        }
    }
}
