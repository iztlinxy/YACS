pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"
import "../../services/updates/YacsRelease.js" as Release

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
        if (monitor.checking) return "Checking for updates…"
        if (monitor.error) return "Could not check for updates"
        if (!monitor.installedVersion) return "Installed YACS version unavailable"
        if (monitor.updateAvailable) return "YACS " + monitor.latestVersion + " is available"
        if (!monitor.latestVersion) return "No published YACS release found"
        if (monitor.installedVersion !== monitor.latestVersion) return "Your version is ahead of the latest release"
        return "You're up to date"
    }
    readonly property bool busy: monitor.checking || monitor.applying
    readonly property var history: {
        const releases = monitor.history ?? []
        const rows = releases.slice(0, 6)
        const version = Release.parseVersion(monitor.installedVersion)
        if (!version || !releases.length || rows.some(row => row.version.value === version.value))
            return rows

        const published = releases.find(row => row.version.value === version.value)
        const entry = published ?? { version, tag: "v" + version.value, localOnly: true }
        if (rows.length === 6) rows.pop()
        const index = rows.findIndex(row => Release.compareVersions(version, row.version) > 0)
        rows.splice(index < 0 ? rows.length : index, 0, entry)
        return rows
    }
    property string launchError: ""
    spacing: 18

    function openLink(url: string) {
        launchError = Qt.openUrlExternally(url) ? "" : "Could not open GitHub in your browser."
    }

    SettingsCard {
        Layout.fillWidth: true
        radius: 22
        Accessible.role: Accessible.StaticText
        Accessible.name: root.summary + ". Installed: " + (root.monitor.installedVersion || "Unavailable")
        Accessible.description: root.lastChecked ? "Last checked " + root.lastChecked : ""

        Item { Layout.preferredHeight: 6 }
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            radius: 15
            color: "transparent"
            border.width: !root.busy && !root.monitor.error && !root.monitor.updateAvailable ? 2 : 0
            border.color: Caelestia.muted

            MaterialIcon {
                anchors.centerIn: parent
                text: root.busy ? Symbols.refresh : root.monitor.error ? Symbols.info
                    : root.monitor.updateAvailable ? Symbols.system_update_alt
                    : root.monitor.latestVersion ? Symbols.check : Symbols.system_update_alt
                font.pixelSize: !root.busy && !root.monitor.error && !root.monitor.updateAvailable ? 20 : 30
                color: root.monitor.error ? Caelestia.error : Caelestia.muted
                RotationAnimator on rotation {
                    running: root.busy
                    from: 0
                    to: 360
                    duration: 1200
                    loops: Animation.Infinite
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            UpdateText {
                Layout.fillWidth: true
                text: root.summary
                font.pixelSize: 16
                horizontalAlignment: Text.AlignHCenter
            }
            UpdateText {
                Layout.fillWidth: true
                text: "Installed: " + (root.monitor.installedVersion || "Unavailable")
                font.pixelSize: 12
                color: Caelestia.muted
                horizontalAlignment: Text.AlignHCenter
            }
        }
        UpdateAction {
            objectName: "checkForUpdates"
            Layout.fillWidth: true
            text: root.monitor.checking ? "Checking…" : root.monitor.applying ? "Updating…" : "Check for updates"
            glyph: Symbols.refresh
            enabled: !root.busy
            onClicked: {
                root.launchError = ""
                root.monitor.check()
            }
        }
        UpdateAction {
            objectName: "applyUpdate"
            Layout.fillWidth: true
            visible: !!root.monitor.downloadUrl && root.monitor.packageInstall
            text: "Update YACS files"
            glyph: Symbols.system_update_alt
            selected: true
            enabled: !root.busy
            onClicked: root.monitor.applyUpdate()
        }
        UpdateText {
            Layout.fillWidth: true
            visible: !!root.monitor.downloadUrl && !root.monitor.packageInstall
            text: "Automatic file updates are available for copies extracted from the YACS release ZIP."
            font.pixelSize: 12
            color: Caelestia.muted
        }
        UpdateText {
            Layout.fillWidth: true
            visible: text !== ""
            text: [root.monitor.error, root.launchError].filter(Boolean).join("\n")
            font.pixelSize: 12
            color: Caelestia.error
        }
        UpdateText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.monitor.updateMessage
            font.pixelSize: 12
            color: root.monitor.updateFailed ? Caelestia.error : Caelestia.muted
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SectionLabel { text: "General" }
        SettingsSurface {
            Layout.fillWidth: true
            implicitHeight: general.implicitHeight
            radius: 22
            clip: true

            Column {
                id: general
                width: parent.width
                bottomPadding: installation.checked ? 12 : 0

                Item {
                    width: parent.width
                    height: Math.max(52, channelLabels.implicitHeight + 18)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        ColumnLayout {
                            id: channelLabels
                            Layout.fillWidth: true
                            spacing: 4
                            UpdateText { Layout.fillWidth: true; text: "Update channel" }
                            UpdateText {
                                Layout.fillWidth: true
                                text: root.monitor.includeBeta ? "Stable and beta releases" : "Stable releases"
                                font.pixelSize: 12
                                color: Caelestia.muted
                            }
                        }
                        ChannelChoice {
                            objectName: "updateChannelChoice"
                            Layout.preferredWidth: 116
                            enabled: !root.busy
                        }
                    }
                }
                Divider {}
                SettingRow {
                    id: indicatorRow
                    objectName: "updateIndicator"
                    width: parent.width
                    text: "Show update indicator"
                    description: "Show an icon in the sidebar when updates are available"
                    selected: Desktop.enabled("updateIndicator")
                    grouped: true
                    onClicked: Desktop.toggle("updateIndicator")
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(indicatorRow)
                }
                Divider {}
                SettingsButton {
                    id: installation
                    objectName: "customizeInstallation"
                    width: parent.width
                    height: 40
                    text: "Customize installation"
                    glyph: Symbols.tune
                    trailingGlyph: checked ? Symbols.expand_less : Symbols.expand_more
                    checkable: true
                    Accessible.expanded: checked
                    onActiveFocusChanged: if (activeFocus) root.revealRequested(installation)
                }
                ColumnLayout {
                    objectName: "installationDetails"
                    x: 14
                    width: parent.width - 28
                    visible: installation.checked
                    spacing: 10

                    UpdateText {
                        Layout.fillWidth: true
                        text: root.monitor.packageInstall ? "Release ZIP installation" : "Working copy installation"
                    }
                    UpdateText {
                        Layout.fillWidth: true
                        text: root.monitor.configPath()
                        font.pixelSize: 12
                        color: Caelestia.muted
                        wrapMode: Text.WrapAnywhere
                    }
                    UpdateText {
                        Layout.fillWidth: true
                        text: root.monitor.packageInstall
                            ? "Updates preserve local changes and create a backup before restarting the desktop applications."
                            : "Install a YACS release ZIP in a separate folder to use automatic file updates."
                        font.pixelSize: 12
                        color: Caelestia.muted
                    }
                    UpdateAction {
                        Layout.fillWidth: true
                        text: "View latest release"
                        glyph: Symbols.open_in_new
                        onClicked: root.openLink(root.monitor.releaseUrl)
                    }
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 6

        SectionLabel { text: "Version History" }
        SettingsCard {
            Layout.fillWidth: true
            radius: 22

            Column {
                id: timeline
                objectName: "versionTimeline"
                Layout.fillWidth: true

                Repeater {
                    model: root.history
                    delegate: Button {
                        id: releaseEntry
                        required property var modelData
                        required property int index
                        readonly property bool installed: modelData.version.value === root.monitor.installedVersion
                        objectName: "release_" + modelData.tag
                        width: timeline.width
                        height: 34
                        leftPadding: 30
                        rightPadding: 8
                        text: modelData.tag
                        enabled: !modelData.localOnly
                        hoverEnabled: enabled
                        Accessible.name: text + (installed ? ", installed version" : "") + (enabled ? ". View release." : "")
                        onClicked: root.openLink(root.monitor.releasesUrl + "/tag/" + modelData.tag)
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(releaseEntry)

                        background: Rectangle {
                            radius: 10
                            color: releaseEntry.hovered ? Caelestia.high : "transparent"
                            border.width: releaseEntry.visualFocus ? 1 : 0
                            border.color: Caelestia.primary
                        }
                        Rectangle {
                            x: 8
                            y: releaseEntry.index === 0 ? 17 : 0
                            width: 1
                            height: root.history.length === 1 ? 0
                                : releaseEntry.index === 0 || releaseEntry.index === root.history.length - 1 ? 17 : 34
                            color: Caelestia.divider
                        }
                        Rectangle {
                            x: 8.5 - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 29
                            height: width
                            radius: width / 2
                            color: releaseEntry.installed ? Caelestia.primaryContainer : "transparent"
                            Rectangle {
                                anchors.centerIn: parent
                                width: releaseEntry.installed ? 15 : 5
                                height: width
                                radius: width / 2
                                color: releaseEntry.installed ? Caelestia.primary : Caelestia.divider
                            }
                        }
                        contentItem: RowLayout {
                            spacing: 6
                            MaterialIcon {
                                text: Symbols.sell
                                font.pixelSize: 15
                                color: releaseEntry.installed ? Caelestia.text : Caelestia.muted
                            }
                            UpdateText {
                                Layout.fillWidth: true
                                text: releaseEntry.text
                                font.pixelSize: 12
                                color: releaseEntry.installed ? Caelestia.text : Caelestia.muted
                                elide: Text.ElideRight
                                wrapMode: Text.NoWrap
                            }
                        }
                    }
                }
            }
            UpdateText {
                Layout.fillWidth: true
                visible: root.history.length === 0
                text: root.monitor.checking ? "Loading version history…" : "Check for updates to load version history."
                font.pixelSize: 12
                color: Caelestia.muted
            }
            UpdateAction {
                Layout.fillWidth: true
                visible: root.history.length === 0 || (root.monitor.history ?? []).length > root.history.length
                text: "View all releases"
                glyph: Symbols.open_in_new
                onClicked: root.openLink(root.monitor.releasesUrl)
            }
        }
    }

    component SectionLabel: UpdateText {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        font.pixelSize: 13
        color: Caelestia.muted
        Accessible.role: Accessible.Heading
        Accessible.name: text
    }
    component Divider: Rectangle {
        width: parent.width
        height: 1
        color: Qt.alpha(Caelestia.divider, 0.4)
    }
    component UpdateText: UiText {
        Layout.minimumWidth: 0
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        font.pixelSize: 14
        color: Caelestia.text
    }
    component UpdateAction: SettingsAction {
        id: updateButton
        implicitHeight: 40
        contentItem: RowLayout {
            spacing: 8
            Item { Layout.fillWidth: true }
            MaterialIcon { text: updateButton.glyph; font.pixelSize: 16; color: Caelestia.muted }
            UpdateText { text: updateButton.text; font.pixelSize: 14 }
            Item { Layout.fillWidth: true }
        }
        onActiveFocusChanged: if (activeFocus) root.revealRequested(updateButton)
    }
    component ChannelChoice: ComboBox {
        id: choice
        model: ["Stable", "Beta"]
        currentIndex: root.monitor.includeBeta ? 1 : 0
        implicitHeight: 32
        leftPadding: 10
        rightPadding: 40
        Accessible.name: "Update channel"
        font.family: Typography.sans
        font.pixelSize: 13
        background: Rectangle {
            width: choice.width - 34
            height: choice.height
            radius: 16
            color: Caelestia.high
            border.width: choice.visualFocus ? 2 : 0
            border.color: Caelestia.primary
        }
        contentItem: UpdateText {
            text: choice.currentText
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
        }
        indicator: Rectangle {
            x: choice.width - width
            width: 30
            height: 30
            anchors.verticalCenter: parent.verticalCenter
            radius: 10
            color: choice.hovered ? Caelestia.highest : Caelestia.high
            MaterialIcon {
                anchors.centerIn: parent
                text: choice.popup.visible ? Symbols.expand_less : Symbols.expand_more
                font.pixelSize: 18
                color: Caelestia.muted
            }
        }
        delegate: ItemDelegate {
            id: entry
            required property string modelData
            required property int index
            width: choice.popup.width - 12
            height: 36
            highlighted: choice.highlightedIndex === index
            contentItem: UpdateText { text: entry.modelData; font.pixelSize: 13 }
            background: Rectangle {
                radius: 9
                color: choice.currentIndex === entry.index ? Caelestia.primaryContainer
                    : entry.highlighted || entry.hovered ? Caelestia.highest : "transparent"
            }
        }
        popup: Popup {
            y: choice.height + 4
            width: choice.width
            padding: 6
            implicitHeight: contentItem.implicitHeight + 12
            contentItem: ListView {
                implicitHeight: contentHeight
                model: choice.popup.visible ? choice.delegateModel : null
                currentIndex: choice.highlightedIndex
            }
            background: Rectangle { radius: 15; color: Caelestia.high; border.color: Caelestia.divider }
        }
        onActivated: index => root.monitor.setChannel(index === 1 ? "beta" : "stable")
        onActiveFocusChanged: if (activeFocus) root.revealRequested(choice)
    }
}
