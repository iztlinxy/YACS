pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../settings"

ColumnLayout {
    id: root
    required property bool recording
    property bool expanded: true
    readonly property var recordings: scan.data?.recordings ?? []
    spacing: 4

    onRecordingChanged: if (!recording && scan.active && !scan.running) scan.run()

    Process {
        id: scan
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command",
                  FileStore.read(Qt.resolvedUrl("../../services/utilities/recording/Get-Recordings.ps1").toString())]
        format: "json"
        interval: 10000
        timeout: 5000
        active: root.visible && root.expanded
    }

    ItemDelegate {
        id: heading
        font.family: Typography.sans
        Layout.fillWidth: true
        implicitHeight: 33
        text: "Recordings"
        Accessible.expanded: root.expanded
        onClicked: root.expanded = !root.expanded
        background: Rectangle {
            radius: 9
            color: heading.hovered || heading.visualFocus ? Caelestia.high : "transparent"
        }
        contentItem: RowLayout {
            spacing: 9
            MaterialIcon {
                text: Symbols.video_library
                font.pixelSize: 14
                color: Caelestia.text
            }
            UiText {
                Layout.fillWidth: true
                text: heading.text
                color: Caelestia.text
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            MaterialIcon {
                text: root.expanded ? Symbols.expand_less : Symbols.expand_more
                font.pixelSize: 16
                color: Caelestia.muted
            }
        }
    }

    UiText {
        Layout.fillWidth: true
        Layout.preferredHeight: 44
        visible: root.expanded && root.recordings.length === 0
        text: scan.running && !scan.data ? "Looking for recordings…"
            : scan.error && scan.error !== "Stopped" ? "Could not read recordings" : "No recordings found"
        color: Caelestia.muted
        font.pixelSize: 13
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    ListView {
        id: files
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(count, 3) * 32
        model: root.recordings
        visible: root.expanded && count > 0
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        delegate: ItemDelegate {
            id: file
            font.family: Typography.sans
            required property var modelData
            width: files.width
            height: 32
            text: modelData.name
            onClicked: Qt.openUrlExternally(modelData.url)
            background: Rectangle {
                radius: 8
                color: file.hovered || file.visualFocus ? Caelestia.highest : Caelestia.high
            }
            contentItem: UiText {
                text: file.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                color: Caelestia.text
                font.pixelSize: 12
            }
        }
    }
}
