pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Yasb
import "../../settings"

ColumnLayout {
    id: root
    required property string version
    signal revealRequested(Item item)
    property string launchError: ""
    spacing: 12

    function openLink(url: string) {
        launchError = Qt.openUrlExternally(url) ? "" : "Could not open the link in your browser."
    }

    Process {
        id: probe
        property bool unavailable: false
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
            "-Command", FileStore.read(Qt.resolvedUrl("../../services/system/Get-SystemInfo.ps1").toString())]
        format: "json"
        timeout: 5000
        onFailed: unavailable = true
        onFinished: code => unavailable = code !== 0 || !data?.hostname
        Component.onCompleted: run()
    }

    SettingsSurface {
        Layout.fillWidth: true
        implicitHeight: 182
        radius: 22
        Column {
            anchors.centerIn: parent
            spacing: 5
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "yacs.svg"
                sourceSize: Qt.size(208, 152)
                width: 104
                height: 76
            }
            UiText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "YACS"
                font.pixelSize: 32
                font.weight: Font.DemiBold
                color: Caelestia.text
                Accessible.name: "YACS, Yet Another Caelestia Style"
            }
            AboutText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.version ? "v" + root.version : "Version unavailable"
                font.pixelSize: 13
            }
        }
    }

    SettingsAction {
        id: retry
        objectName: "retrySystemInfo"
        Layout.fillWidth: true
        visible: probe.unavailable && !probe.running
        glyph: Symbols.refresh
        text: "System information unavailable. Retry"
        onClicked: probe.run()
        onActiveFocusChanged: if (activeFocus) root.revealRequested(retry)
    }

    InfoGroup {
        title: "System"
        rows: [
            { label: "Hostname", value: probe.data?.hostname },
            { label: "Device", value: probe.data?.device },
            { label: "Operating system", value: Qt.platform.os === "windows"
                ? ["Windows", Number(probe.data?.build) >= 22000 ? "11" : "", probe.data?.release].filter(Boolean).join(" ")
                : Qt.platform.os },
            { label: "Build", value: probe.data?.build },
            { label: "Firmware", value: probe.data?.firmware }
        ]
    }

    InfoGroup {
        title: "Software"
        rows: [
            { label: "YACS", value: root.version },
            { label: "YASB", value: Qt.application.version },
            { label: "GlazeWM", value: probe.data?.wm }
        ]
    }

    component Heading: UiText {
        Layout.leftMargin: 6
        font.pixelSize: 13
        color: Caelestia.text
        Accessible.role: Accessible.Heading
    }

    component InfoGroup: ColumnLayout {
        id: group
        required property string title
        required property var rows
        Layout.fillWidth: true
        spacing: 6
        Heading { text: group.title }
        SettingsSurface {
            Layout.fillWidth: true
            implicitHeight: list.implicitHeight
            Column {
                id: list
                width: parent.width
                Repeater {
                    model: group.rows
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        width: list.width
                        height: Math.max(36, fields.implicitHeight + 12)
                        Rectangle {
                            visible: row.index > 0
                            x: 14
                            width: parent.width - 28
                            height: 1
                            color: Caelestia.divider
                        }
                        RowLayout {
                            id: fields
                            anchors.centerIn: parent
                            width: parent.width - 28
                            spacing: 12
                            AboutText {
                                text: row.modelData.label
                                color: Caelestia.text
                            }
                            AboutText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                horizontalAlignment: Text.AlignRight
                                wrapMode: Text.WrapAnywhere
                                textFormat: Text.PlainText
                                text: row.modelData.value || (probe.running ? "…" : "Unavailable")
                            }
                        }
                    }
                }
            }
        }
    }

    Heading { text: "Project and credits" }
    SettingsCard {
        Layout.fillWidth: true
        AboutText {
            Layout.fillWidth: true
            text: "Inspired by Caelestia Shell. YASB supplies the desktop panels and GlazeWM manages window tiling."
        }
        Repeater {
            model: [
                { label: "YACS repository", url: "https://github.com/iztlinxy/YACS" },
                { label: "Release notes", url: "https://github.com/iztlinxy/YACS/releases" },
                { label: "Caelestia Shell", url: "https://github.com/caelestia-dots/shell" },
                { label: "YASB", url: "https://github.com/amnweb/yasb" },
                { label: "GlazeWM", url: "https://github.com/glzr-io/glazewm" }
            ]
            delegate: SettingsAction {
                id: link
                required property var modelData
                Layout.fillWidth: true
                text: modelData.label
                glyph: Symbols.open_in_new
                onClicked: root.openLink(modelData.url)
                onActiveFocusChanged: if (activeFocus) root.revealRequested(link)
            }
        }
        AboutText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.launchError
            color: Caelestia.error
        }
    }


    component AboutText: UiText {
        font.pixelSize: 12
        wrapMode: Text.WordWrap
        color: Caelestia.muted
    }
}
