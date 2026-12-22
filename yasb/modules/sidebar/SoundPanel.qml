pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtQuick.Templates as T
import Yasb
import "../../components"
import "../../settings"

StatusPanel {
    id: root
    required property AudioOutput output
    required property AudioInput input
    property string expandedEndpoint: ""
    property bool settingsFailed: false
    readonly property int appRowHeight: 32

    title: "Sound"
    heading: ""
    width: 376
    onVisibleChanged: {
        if (visible) output.refreshApps()
        else {
            expandedEndpoint = ""
            settingsFailed = false
        }
    }
    Connections {
        target: root.output
        enabled: root.visible
        function onDeviceChanged() { root.output.refreshApps() }
    }

    Row {
        id: titleRow
        height: 24
        spacing: 4
        AudioText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            font.pixelSize: 14
            font.weight: Font.DemiBold
        }
        AudioIconButton {
            width: 24
            height: parent.height
            text: "Sound settings"
            glyph: Symbols.tune
            onClicked: {
                root.settingsFailed = !Qt.openUrlExternally("ms-settings:sound")
                if (!root.settingsFailed) root.close()
            }
        }
    }
    Rectangle {
        id: endpointCard
        width: parent.width
        height: endpoints.implicitHeight + 20
        radius: 16
        color: Caelestia.card

        Column {
            id: endpoints
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 6

            Endpoint {
                width: endpoints.width
                endpoint: root.output
                label: "Output"
                idleName: "No output device"
                glyph: Symbols.volume_up
                muteGlyph: Symbols.volume_off
                expanded: root.expandedEndpoint === label
            }
            Rectangle {
                width: endpoints.width
                height: 1
                color: Caelestia.divider
            }
            Endpoint {
                width: endpoints.width
                endpoint: root.input
                label: "Microphone"
                idleName: "No input device"
                glyph: Symbols.mic
                muteGlyph: Symbols.mic_off
                expanded: root.expandedEndpoint === label
            }
        }
    }

    AudioLineButton {
        id: appsHeader
        width: parent.width
        height: 26
        leftPadding: 0
        rightPadding: 2
        text: "Apps · " + root.output.apps.length
        glyph: checked ? Symbols.expand_less : Symbols.expand_more
        checkable: true
        checked: true
        mutedText: true
        Accessible.expanded: checked
        onClicked: if (checked) root.output.refreshApps()
    }
    Rectangle {
        width: parent.width
        height: apps.height + 16
        visible: appsHeader.checked && apps.count > 0
        radius: 16
        color: Caelestia.card

        ListView {
            id: apps
            readonly property real room: root.ownerBar.height - titleRow.height - endpointCard.height
                - appsHeader.height - 2 * (root.padding + root.dockInset) - 48
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 8
            height: Math.min(count * root.appRowHeight, 5 * root.appRowHeight, Math.max(root.appRowHeight, room))
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            // Keep each slider alive as the audio service publishes volume changes.
            model: appsHeader.checked ? root.output.apps.length : 0

            delegate: RowLayout {
                id: application
                required property int index
                readonly property var session: root.output.apps[index]
                readonly property string appName: session?.name || "App"
                readonly property bool muted: session?.muted ?? false

                width: apps.width - (apps.contentHeight > apps.height ? 6 : 0)
                height: root.appRowHeight
                spacing: 4
                enabled: !!session

                AudioIconButton {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    text: (application.muted ? "Unmute " : "Mute ") + application.appName
                    glyph: application.muted ? Symbols.volume_off : Symbols.apps
                    iconSource: application.session?.icon || ""
                    dimmed: application.muted
                    onClicked: root.output.setAppMuted(application.session.key, !application.muted)
                }
                AudioText {
                    Layout.preferredWidth: 84
                    Layout.minimumWidth: 0
                    text: application.appName
                    elide: Text.ElideRight
                    color: application.muted ? Caelestia.muted : Caelestia.text
                }
                VolumeStrip {
                    Layout.fillWidth: true
                    label: application.appName + " volume"
                    level: application.session?.volume ?? 0
                    muted: application.muted
                    compact: true
                    playFeedback: true
                    onLevelRequested: value => root.output.setAppVolume(application.session.key, value)
                }
            }
        }
    }
    AudioText {
        width: parent.width
        visible: appsHeader.checked && root.output.apps.length === 0
        text: "No apps playing audio"
        color: Caelestia.muted
    }
    AudioText {
        width: parent.width
        visible: root.settingsFailed
        text: "Could not open Windows Sound settings."
        wrapMode: Text.WordWrap
        color: Caelestia.error
    }

    component Endpoint: Column {
        id: deviceControls
        // Both audio services expose the same endpoint controls.
        required property var endpoint
        required property string label
        required property string idleName
        required property string glyph
        required property string muteGlyph
        required property bool expanded
        spacing: 2

        RowLayout {
            width: parent.width
            height: 34
            spacing: 4
            enabled: deviceControls.endpoint.available
            AudioIconButton {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 30
                text: (deviceControls.endpoint.muted ? "Unmute " : "Mute ") + deviceControls.label
                glyph: deviceControls.endpoint.muted ? deviceControls.muteGlyph : deviceControls.glyph
                onClicked: deviceControls.endpoint.toggleMute()
            }
            VolumeStrip {
                Layout.fillWidth: true
                label: deviceControls.label + " volume"
                level: deviceControls.endpoint.volume
                muted: deviceControls.endpoint.muted
                playFeedback: deviceControls.endpoint === root.output
                onLevelRequested: value => deviceControls.endpoint.setVolume(value)
            }
        }
        AudioLineButton {
            width: parent.width
            height: 32
            text: deviceControls.endpoint.deviceName || deviceControls.idleName
            enabled: deviceControls.endpoint.devices.length > 1
            glyph: enabled ? deviceControls.expanded ? Symbols.expand_less : Symbols.expand_more : ""
            Accessible.description: deviceControls.label + " device"
            Accessible.expanded: deviceControls.expanded
            onClicked: root.expandedEndpoint = deviceControls.expanded ? "" : deviceControls.label
        }
        ListView {
            width: parent.width
            height: Math.min(count, 3) * 30
            visible: deviceControls.expanded && count > 1
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: deviceControls.expanded ? deviceControls.endpoint.devices : null
            ScrollBar.vertical: ScrollBar {}
            delegate: AudioLineButton {
                id: device
                required property var modelData
                width: ListView.view.width - (ListView.view.count > 3 ? 6 : 0)
                height: 30
                text: modelData.name
                glyph: modelData.current ? Symbols.check : ""
                highlighted: modelData.current
                Accessible.role: Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: modelData.current
                onClicked: {
                    if (!modelData.current) deviceControls.endpoint.setDevice(modelData.id)
                    root.expandedEndpoint = ""
                }
            }
        }
    }

    component VolumeStrip: RowLayout {
        id: volume
        required property string label
        required property int level
        required property bool muted
        property bool compact: false
        property bool playFeedback: false
        signal levelRequested(int value)
        spacing: 4

        TrackSlider {
            id: slider
            Layout.fillWidth: true
            implicitHeight: volume.compact ? 26 : 32
            trackThickness: volume.compact ? 4 : 6
            thumbWidth: volume.compact ? 10 : 14
            thumbHeight: thumbWidth
            thumbBorderWidth: 0
            muted: volume.muted
            to: 100
            stepSize: 1
            value: volume.level
            Accessible.name: volume.label
            onMoved: volume.levelRequested(Math.round(value))
            onPressedChanged: if (!pressed && volume.playFeedback) root.output.beep()
        }
        AudioText {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: volume.enabled ? Math.round(slider.value) + "%" : "—"
            color: Caelestia.muted
        }
    }

    component AudioText: Text {
        textFormat: Text.PlainText
        font.family: Typography.sans
        font.variableAxes: Typography.sansAxes
        font.pixelSize: 12
        color: Caelestia.text
    }
    component AudioButton: T.Button {
        id: button
        padding: 0
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        background: Rectangle {
            radius: 8
            color: button.highlighted ? Caelestia.primaryContainer : button.down ? Caelestia.highest
                : button.hovered ? Caelestia.high : "transparent"
            border.width: button.visualFocus ? 1 : 0
            border.color: Caelestia.primary
        }
    }
    component AudioIconButton: AudioButton {
        id: button
        required property string glyph
        property url iconSource
        property bool dimmed: false
        implicitWidth: 28
        implicitHeight: 28
        ToolTip.visible: hovered && enabled
        ToolTip.delay: 500
        ToolTip.text: button.text
        contentItem: Item {
            opacity: button.enabled && !button.dimmed ? 1 : 0.5
            Image {
                id: icon
                anchors.centerIn: parent
                width: 16
                height: 16
                sourceSize: Qt.size(32, 32)
                source: button.iconSource
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            MaterialIcon {
                anchors.fill: parent
                visible: icon.status !== Image.Ready
                text: button.glyph
                font.pixelSize: 16
                color: Caelestia.text
            }
        }
    }
    component AudioLineButton: AudioButton {
        id: button
        property string glyph: ""
        property bool mutedText: false
        leftPadding: 10
        rightPadding: 10
        contentItem: RowLayout {
            spacing: 6
            AudioText {
                Layout.fillWidth: true
                text: button.text
                elide: Text.ElideRight
                color: button.mutedText ? Caelestia.muted : Caelestia.text
            }
            MaterialIcon {
                visible: button.glyph !== ""
                text: button.glyph
                font.pixelSize: 14
                color: Caelestia.muted
            }
        }
    }
}
