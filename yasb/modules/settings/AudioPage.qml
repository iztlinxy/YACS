pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import "../../components"
import "../../settings"

Column {
    id: root
    required property AudioOutput output
    required property AudioInput input
    signal revealRequested(Item item)

    spacing: 14
    Component.onCompleted: output.refreshApps()
    Connections {
        target: root.output
        function onDeviceChanged() { root.output.refreshApps() }
    }

    EndpointCard {
        width: root.width
        endpoint: root.output
        title: "Output"
        glyph: Symbols.volume_up
        deviceGlyph: Symbols.speaker
        emptyText: "No output devices available"
    }
    EndpointCard {
        width: root.width
        endpoint: root.input
        title: "Input"
        glyph: Symbols.mic
        deviceGlyph: Symbols.mic
        emptyText: "No input devices available"
    }

    Rectangle {
        width: root.width
        height: mixer.implicitHeight
        radius: 18
        color: Caelestia.card

        Column {
            id: mixer
            width: parent.width

            SettingsButton {
                id: appButton
                readonly property int count: root.output.apps.length
                width: mixer.width
                text: "App volumes"
                description: count === 1 ? "1 app playing audio" : count + " apps playing audio"
                glyph: Symbols.tune
                trailingGlyph: checked ? Symbols.expand_less : Symbols.chevron_right
                checkable: true
                Accessible.expanded: checked
                onActiveFocusChanged: if (activeFocus) root.revealRequested(appButton)
                onClicked: if (checked) root.output.refreshApps()
            }

            Repeater {
                // Keep a slider alive while its session publishes volume updates.
                model: appButton.checked ? appButton.count : 0
                delegate: VolumeRow {
                    id: session
                    required property int index
                    readonly property var app: root.output.apps[index]
                    width: mixer.width
                    title: app?.name ?? ""
                    level: app?.volume ?? 0
                    muted: app?.muted ?? false
                    enabled: !!app
                    Component.onCompleted: if (index === 0) Qt.callLater(reveal)
                    function reveal() { root.revealRequested(session) }
                    glyph: muted ? Symbols.volume_off : Symbols.volume_up
                    onLevelRequested: value => root.output.setAppVolume(session.app.key, value)
                    onMuteRequested: root.output.setAppMuted(app.key, !muted)
                }
            }
        }
    }

    component EndpointCard: Rectangle {
        id: card
        // AudioOutput and AudioInput expose the same endpoint controls.
        required property var endpoint
        required property string title
        required property string glyph
        required property string deviceGlyph
        required property string emptyText

        height: rows.implicitHeight
        color: Caelestia.card
        radius: 18

        Column {
            id: rows
            width: card.width

            VolumeRow {
                width: rows.width
                title: card.title
                glyph: card.glyph
                enabled: card.endpoint.available
                level: card.endpoint.volume
                muted: card.endpoint.muted
                prominent: true
                onLevelRequested: value => card.endpoint.setVolume(value)
                onMuteRequested: card.endpoint.toggleMute()
            }
            Divider { width: rows.width }
            SettingRow {
                id: mute
                width: rows.width
                grouped: true
                text: "Muted"
                Accessible.name: card.title + " muted"
                selected: card.endpoint.muted
                enabled: card.endpoint.available
                onClicked: card.endpoint.toggleMute()
                onActiveFocusChanged: if (activeFocus) root.revealRequested(mute)
            }
            Divider { width: rows.width }
            Repeater {
                model: card.endpoint.devices
                delegate: SettingsButton {
                    id: device
                    required property var modelData
                    width: rows.width
                    text: modelData.name
                    glyph: card.deviceGlyph
                    circularIcon: true
                    checked: modelData.current
                    trailingGlyph: checked ? Symbols.check : ""
                    Accessible.role: Accessible.RadioButton
                    Accessible.checked: checked
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(device)
                    onClicked: if (!modelData.current) card.endpoint.setDevice(modelData.id)
                }
            }
            UiText {
                visible: !card.endpoint.devices.length
                width: rows.width
                padding: 14
                text: card.emptyText
                color: Caelestia.muted
                font.pixelSize: 13
                wrapMode: Text.WordWrap
            }
        }
    }

    component Divider: Rectangle {
        height: 2
        color: Caelestia.lowest
    }

    component VolumeRow: RowLayout {
        id: volume
        required property string title
        required property string glyph
        required property int level
        required property bool muted
        property bool prominent: false
        signal levelRequested(int value)
        signal muteRequested()

        height: prominent ? 74 : 62
        spacing: 0
        ActionTile {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            Layout.leftMargin: 6
            iconOnly: true
            glyph: volume.glyph
            glyphColor: volume.muted ? Caelestia.outline : Caelestia.muted
            text: (volume.muted ? "Unmute " : "Mute ") + volume.title
            onClicked: volume.muteRequested()
            onActiveFocusChanged: if (activeFocus) root.revealRequested(volume)
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 14
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: slider.leftPadding
                Layout.rightMargin: slider.rightPadding
                UiText {
                    Layout.fillWidth: true
                    text: volume.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Caelestia.text
                    font.pixelSize: 14
                }
                UiText {
                    text: volume.enabled ? Math.round(slider.value) + "%" : "—"
                    color: Caelestia.muted
                    font.pixelSize: 13
                }
            }
            TrackSlider {
                id: slider
                Layout.fillWidth: true
                prominent: volume.prominent
                muted: volume.muted
                to: 100
                stepSize: 1
                value: volume.level
                Accessible.name: volume.title + " volume"
                onMoved: volume.levelRequested(Math.round(value))
                onActiveFocusChanged: if (activeFocus) root.revealRequested(volume)
            }
        }
    }
}
