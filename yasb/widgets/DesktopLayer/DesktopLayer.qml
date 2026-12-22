pragma ComponentBehavior: Bound

import QtQuick
import Yasb.Bar
import Yasb.Widgets as Builtin
import "../../settings"

// Optional, non-interactive windows behind applications. No hooks into Explorer.
Item {
    id: root
    required property BarBase bar
    implicitWidth: 1
    implicitHeight: 1
    readonly property bool activeScreen: !!root.Window.window?.visible
    readonly property bool clock: Desktop.enabled("desktopClock")
    readonly property bool spectrum: Desktop.enabled("desktopVisualizer")

    Window {
        id: layerWindow
        visible: root.activeScreen && (root.clock || root.spectrum)
        flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnBottomHint
            | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput | Qt.NoDropShadowWindowHint
        transientParent: null
        width: 284
        height: content.implicitHeight + 40
        x: root.Screen.virtualX + root.Screen.width - width - 44
        y: root.Screen.virtualY + root.Screen.height - height - 56
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Caelestia.surface, 0.92)
            radius: 32
            Column {
                id: content
                anchors.centerIn: parent
                width: 244
                spacing: 8
                Loader {
                    active: root.clock && layerWindow.visible
                    width: content.width
                    sourceComponent: Builtin.Clock {
                        bar: root.bar
                        enabled: false
                        padding: 0
                        horizontalAlignment: Text.AlignHCenter
                        settings.locale: Desktop.localeName
                        settings.format: Desktop.enabled("clock24") ? "HH:mm" : "hh:mm AP"
                        settings.font.family: Typography.clock
                        settings.font.pixelSize: 38
                        settings.font.weight: Font.DemiBold
                        color: Caelestia.primary
                    }
                }
                Loader {
                    active: root.clock && layerWindow.visible
                    width: content.width
                    sourceComponent: Builtin.Clock {
                        bar: root.bar
                        enabled: false
                        padding: 0
                        horizontalAlignment: Text.AlignHCenter
                        settings.locale: Desktop.localeName
                        settings.format: "dddd, MMMM d"
                        settings.font.family: Typography.clock
                        settings.font.pixelSize: 16
                        color: Caelestia.text
                    }
                }
                Loader {
                    active: root.spectrum && layerWindow.visible
                    anchors.horizontalCenter: parent.horizontalCenter
                    sourceComponent: Builtin.AudioVisualizer {
                        bar: root.bar
                        settings.hideIdle: false
                        settings.graphHeight: 64
                        settings.barCount: 38
                        settings.barWidth: 3
                        settings.barGap: 3
                        settings.edgeFade: 18
                        settings.color: Caelestia.primary
                    }
                }
            }
        }
    }
}
