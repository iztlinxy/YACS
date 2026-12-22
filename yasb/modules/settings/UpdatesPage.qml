pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components"
import "../../settings"

ColumnLayout {
    id: root
    required property var monitor
    signal revealRequested(Item item)
    readonly property string lastChecked: {
        const checked = monitor.checked
        return checked instanceof Date && !isNaN(checked)
            ? Qt.formatDateTime(checked, Qt.locale(Desktop.localeName), Locale.ShortFormat) : ""
    }
    readonly property string summary: {
        if (monitor.applying) return "Updating YACS…"
        if (monitor.checking) return "Checking for YACS updates…"
        if (monitor.error) return "YACS update check failed"
        if (!monitor.installedVersion) return "Installed YACS version unavailable"
        if (monitor.updateAvailable) return "YACS " + monitor.latestVersion + " is available"
        if (!monitor.latestVersion) return "No published YACS release found"
        if (monitor.installedVersion !== monitor.latestVersion) return "Your YACS version is ahead of the latest release"
        return "YACS is up to date"
    }
    property string launchError: ""
    spacing: 12

    function openLink(url: string) {
        launchError = Qt.openUrlExternally(url) ? "" : "Could not open GitHub in your browser."
    }

    UpdateCard {
        Layout.fillWidth: true
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            Rectangle {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 42
                radius: 15
                color: Caelestia.primaryContainer
                MaterialIcon {
                    anchors.fill: parent
                    text: root.monitor.error ? Symbols.info
                        : !root.monitor.checking && root.monitor.latestVersion
                            && root.monitor.installedVersion === root.monitor.latestVersion ? Symbols.check : Symbols.system_update_alt
                    font.pixelSize: 22
                    color: root.monitor.error ? Caelestia.error : Caelestia.primary
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                UpdateText {
                    Layout.fillWidth: true
                    text: root.summary
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                }
                UpdateText {
                    Layout.fillWidth: true
                    visible: root.lastChecked !== ""
                    text: "Last checked " + root.lastChecked
                    font.pixelSize: 12
                    color: Caelestia.muted
                }
            }
        }
        Flow {
            id: actions
            Layout.fillWidth: true
            spacing: 8
            UpdateAction {
                width: Math.min(actions.width, implicitWidth)
                implicitWidth: 184
                text: "Check for updates"
                glyph: Symbols.refresh
                selected: !root.monitor.downloadUrl
                enabled: !root.monitor.checking && !root.monitor.applying
                onClicked: {
                    root.launchError = ""
                    root.monitor.check()
                }
            }
            UpdateAction {
                width: Math.min(actions.width, implicitWidth)
                implicitWidth: 170
                text: root.monitor.latestVersion ? "View release" : "Browse releases"
                glyph: Symbols.open_in_new
                onClicked: root.openLink(root.monitor.releaseUrl)
            }
        }
        UpdateText {
            Layout.fillWidth: true
            visible: text !== ""
            text: [root.monitor.error, root.launchError].filter(Boolean).join("\n")
            color: Caelestia.error
        }
        UpdateText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.monitor.updateMessage
            color: root.monitor.updateFailed ? Caelestia.error : Caelestia.muted
        }
    }

    UpdateCard {
        Layout.fillWidth: true
        Repeater {
            model: [
                { label: "Installed version", version: root.monitor.installedVersion || "Unavailable" },
                { label: "Latest published version", version: root.monitor.latestVersion || "Unavailable" }
            ]
            delegate: RowLayout {
                id: versionRow
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                UpdateText {
                    Layout.fillWidth: true
                    text: versionRow.modelData.label
                    color: Caelestia.muted
                }
                UpdateText {
                    text: versionRow.modelData.version
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    UpdateCard {
        Layout.fillWidth: true
        visible: !!root.monitor.downloadUrl
        UpdateText {
            Layout.fillWidth: true
            text: root.monitor.packageInstall ? "YACS backs up your files, then restarts the desktop applications to apply the update."
                : "Automatic file updates are available for copies extracted from the YACS release ZIP."
            color: Caelestia.muted
        }
        UpdateAction {
            Layout.preferredWidth: Math.min(180, root.width - 28)
            text: "Update YACS files"
            visible: root.monitor.packageInstall
            glyph: Symbols.system_update_alt
            selected: true
            enabled: !root.monitor.checking && !root.monitor.applying
            onClicked: root.monitor.applyUpdate()
        }
    }

    component UpdateCard: Rectangle {
        default property alias contents: body.data
        implicitHeight: body.implicitHeight + 28
        radius: 18
        color: Caelestia.card
        ColumnLayout {
            id: body
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 14
            spacing: 10
        }
    }
    component UpdateText: Text {
        Layout.minimumWidth: 0
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.family: Typography.sans
        font.variableAxes: Typography.sansAxes
        font.pixelSize: 14
        color: Caelestia.text
    }
    component UpdateAction: ActionTile {
        id: button
        implicitHeight: 38
        onActiveFocusChanged: if (activeFocus) root.revealRequested(button)
    }
}
