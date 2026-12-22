pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../components"
import "../../services"
import "../../settings"

ControlCard {
    id: root
    signal dismissed()
    readonly property bool connected: Utilities.recorder.connected
    readonly property bool recording: connected && Boolean(Utilities.recorder.recording.active)
    readonly property bool paused: recording && Boolean(Utilities.recorder.recording.paused)
    property bool regionSelected: false
    readonly property bool useObs: recording || !regionSelected

    glyph: Symbols.screen_record
    title: "Screen recording"
    subtitle: recording ? (paused ? "Paused" : "Recording")
        : !useObs ? "Select an area" : Utilities.obsStarting ? "Starting recording" : "Ready to record"
    accentIcon: true
    action: sourcePicker
    details: ColumnLayout {
        spacing: 6
        Loader {
            Layout.fillWidth: true
            sourceComponent: root.recording ? transport : startButton
        }
        RecordingHistory {
            Layout.fillWidth: true
            recording: root.recording
        }
    }

    function openRegion() {
        dismissed()
        Utilities.openScreenRecorder()
    }

    function clock(milliseconds: real): string {
        const seconds = Math.floor(Math.max(0, milliseconds) / 1000)
        const hours = Math.floor(seconds / 3600)
        const minutes = Math.floor(seconds / 60) % 60
        const remainder = String(seconds % 60).padStart(2, "0")
        return hours > 0 ? `${hours}:${String(minutes).padStart(2, "0")}:${remainder}` : `${minutes}:${remainder}`
    }

    Component {
        id: sourcePicker
        ComboBox {
            id: selector
            font.family: Typography.sans
            implicitWidth: 116
            implicitHeight: 34
            leftPadding: 27
            rightPadding: 25
            enabled: !root.recording && !Utilities.obsStarting
            model: ["OBS scene", "Area"]
            currentIndex: root.useObs ? 0 : 1
            Accessible.name: "Recording source"
            onActivated: index => root.regionSelected = index === 1
            background: Rectangle {
                radius: 12
                color: selector.down || selector.hovered ? Caelestia.highest : Caelestia.high
                border.width: selector.visualFocus ? 1 : 0
                border.color: Caelestia.primary
            }
            contentItem: UiText {
                text: selector.displayText
                font.pixelSize: 12
                color: selector.enabled ? Caelestia.text : Caelestia.muted
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
            MaterialIcon {
                x: 9
                anchors.verticalCenter: parent.verticalCenter
                text: root.useObs ? Symbols.videocam : Symbols.crop
                font.pixelSize: 16
                color: Caelestia.muted
            }
            indicator: Item {
                x: selector.width - width
                width: 24
                height: selector.height
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: parent.height - 12
                    color: Caelestia.divider
                }
                MaterialIcon {
                    anchors.centerIn: parent
                    text: Symbols.expand_more
                    font.pixelSize: 16
                    color: Caelestia.muted
                }
            }
            delegate: ItemDelegate {
                id: option
                font.family: Typography.sans
                required property int index
                required property string modelData
                width: selector.width - 8
                implicitHeight: 30
                text: modelData
                highlighted: selector.highlightedIndex === index
                contentItem: UiText {
                    text: option.text
                    color: Caelestia.text
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: 8
                    color: option.highlighted ? Caelestia.primaryContainer : Caelestia.high
                }
            }
            popup: Popup {
                y: selector.height + 4
                width: selector.width
                padding: 4
                contentItem: ListView {
                    implicitHeight: contentHeight
                    model: selector.delegateModel
                    currentIndex: selector.highlightedIndex
                }
                background: Rectangle { radius: 12; color: Caelestia.high }
            }
        }
    }

    Component {
        id: startButton
        ColumnLayout {
            UiText {
                Layout.fillWidth: true
                visible: root.useObs && text !== ""
                text: Utilities.obsStartMessage
                color: Caelestia.muted
                wrapMode: Text.WordWrap
                font.pixelSize: 12
            }
            ActionTile {
                Layout.alignment: Qt.AlignRight
                implicitWidth: 94
                implicitHeight: 36
                selected: true
                enabled: !root.useObs || !Utilities.obsStarting
                text: root.useObs ? "Record" : "Snipping Tool"
                glyph: root.useObs ? Symbols.screen_record : Symbols.crop
                Accessible.name: root.useObs ? "Start recording in OBS" : "Open area recording in Snipping Tool"
                onClicked: root.useObs ? Utilities.startObsRecording() : root.openRegion()
            }
        }
    }
    Component {
        id: transport
        RowLayout {
            spacing: 8
            Rectangle {
                Layout.preferredWidth: badge.implicitWidth + 14
                Layout.preferredHeight: 25
                radius: height / 2
                color: root.paused ? Caelestia.highest : Qt.alpha(Caelestia.error, 0.2)
                UiText {
                    id: badge
                    anchors.centerIn: parent
                    text: root.paused ? "PAUSA" : "REC"
                    color: root.paused ? Caelestia.text : Caelestia.error
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
            }
            UiText {
                Layout.fillWidth: true
                text: `${root.paused ? "Paused" : "Recording"} · ${root.clock(Utilities.recorder.recording.duration ?? 0)}`
                elide: Text.ElideRight
                color: Caelestia.text
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            ActionTile {
                implicitWidth: 34
                implicitHeight: 36
                iconOnly: true
                text: root.paused ? "Resume recording" : "Pause recording"
                glyph: root.paused ? Symbols.play_arrow : Symbols.pause
                selected: root.paused
                onClicked: Utilities.recorder.toggleRecordPause()
            }
            ActionTile {
                id: stopButton
                implicitWidth: 51
                implicitHeight: 36
                iconOnly: true
                glyphColor: Caelestia.surface
                text: "Stop recording"
                glyph: Symbols.stop
                onClicked: Utilities.recorder.toggleRecord()
                background: Rectangle {
                    radius: height / 2
                    color: stopButton.hovered || stopButton.down ? Qt.tint(Caelestia.error, Qt.alpha(Caelestia.surface, 0.18)) : Caelestia.error
                    border.width: stopButton.visualFocus ? 1 : 0
                    border.color: Caelestia.surface
                }
            }
        }
    }
}
