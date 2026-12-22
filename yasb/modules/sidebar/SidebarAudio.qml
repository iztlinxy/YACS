pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Yasb
import Yasb.Bar
import "../../settings"

Column {
    id: root
    required property BarBase bar

    function togglePopup() {
        if (root.Window.window?.visible) panel.toggle()
    }

    AudioOutput { id: playback }
    AudioInput { id: capture }

    AudioTrigger {
        visible: Desktop.enabled("volume")
        endpoint: playback
        scrollStep: Desktop.volumeStep
        text: "Volume"
        glyph: playback.muted ? Symbols.volume_off : playback.volume === 0 ? Symbols.volume_mute
            : playback.volume < 34 ? Symbols.volume_down : playback.volume < 67 ? Symbols.volume_down_alt : Symbols.volume_up
    }
    AudioTrigger {
        visible: Desktop.enabled("microphone")
        endpoint: capture
        scrollStep: 2
        text: "Microphone"
        glyph: capture.muted ? Symbols.mic_off : Symbols.mic
    }

    SoundPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        output: playback
        input: capture
    }

    component AudioTrigger: T.Button {
        id: button
        required property var endpoint
        required property string glyph
        required property int scrollStep

        implicitWidth: 24
        implicitHeight: 22
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.name: text + (!endpoint.available ? ", unavailable" : endpoint.muted ? ", muted" : ", " + endpoint.volume + "%")
        Accessible.expanded: panel.visible
        onClicked: root.togglePopup()

        TapHandler {
            enabled: button.endpoint.available
            acceptedButtons: Qt.RightButton
            onTapped: button.endpoint.toggleMute()
        }
        WheelHandler {
            target: null
            enabled: button.endpoint.available
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                const delta = event.angleDelta.y || event.angleDelta.x
                if (delta !== 0) {
                    const volume = button.endpoint.volume + Math.sign(delta) * button.scrollStep
                    button.endpoint.setVolume(Math.max(0, Math.min(100, volume)))
                }
            }
        }
        background: Rectangle {
            radius: height / 2
            color: button.down ? Qt.alpha(Caelestia.text, 0.18)
                : button.hovered || button.visualFocus ? Qt.alpha(Caelestia.text, 0.12) : "transparent"
        }
        contentItem: MaterialIcon {
            text: button.glyph
            font.pixelSize: 16
            color: Caelestia.text
        }
    }
}
