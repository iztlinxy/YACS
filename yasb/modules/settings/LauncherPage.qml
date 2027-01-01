pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../settings"
import "../launcher/Apps.js" as Apps
import "../launcher/Actions.js" as Actions

ColumnLayout {
    id: root
    signal revealRequested(Item item)
    spacing: 12

    component Heading: UiText {
        Layout.fillWidth: true
        font.pixelSize: 16
        font.weight: Font.DemiBold
        color: Caelestia.text
    }
    component Hint: UiText {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.pixelSize: 12
        color: Caelestia.muted
    }
    component Field: TextField {
        id: editor
        font.family: Typography.sans
        font.pixelSize: 14
        color: Caelestia.text
        placeholderTextColor: Caelestia.muted
        selectByMouse: true
        padding: 10
        background: Rectangle {
            color: Caelestia.low
            radius: 12
            border.color: editor.activeFocus ? Caelestia.primary : Caelestia.divider
        }
        onActiveFocusChanged: if (activeFocus) root.revealRequested(editor)
    }
    component Option: SettingRow {
        id: option
        required property string key
        Layout.fillWidth: true
        text: Desktop.options.find(entry => entry.key === key)?.label ?? key
        selected: Desktop.enabled(key)
        grouped: true
        onClicked: Desktop.toggle(key)
        onActiveFocusChanged: if (activeFocus) root.revealRequested(option)
    }
    component Choices: RowLayout {
        required property string key
        required property var values
        required property string label
        id: choices
        Layout.fillWidth: true
        Hint { text: choices.label }
        Repeater {
            model: choices.values
            delegate: SettingsAction {
                id: choice
                required property int modelData
                Layout.preferredWidth: 52
                Layout.preferredHeight: 34
                text: String(modelData)
                selected: Desktop[choices.key] === modelData
                Accessible.name: choices.label + " " + text
                onClicked: Desktop.setPreference(choices.key, modelData)
                onActiveFocusChanged: if (activeFocus) root.revealRequested(choice)
            }
        }
    }

    Heading { text: "Appearance and search" }
    SettingsCard {
        Layout.fillWidth: true
        Choices { label: "Width (px)"; key: "launcherWidth"; values: [500, 600, 720] }
        Choices { label: "Result limit"; key: "resultLimit"; values: [10, 20, 40, 80] }
        Option { key: "launcherFuzzy" }
        Option { key: "launcherFrequent" }
        Hint { text: "Frequency counts stay on this PC. Pinned apps keep their order." }
        SettingsAction {
            text: "Clear counts"
            enabled: !!Desktop.overrides.launchCounts
            onClicked: Desktop.setPreference("launchCounts", null)
            onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
        }
    }

    Heading { text: "Tools and prefixes" }
    SettingsCard {
        Layout.fillWidth: true
        Hint { text: "Use a symbol or 1–6 lowercase letters. Add a space after letter prefixes. Default shortcuts are reserved." }
        Repeater {
            model: Desktop.launcherTools
            delegate: RowLayout {
                id: toolRow
                required property var modelData
                Layout.fillWidth: true
                Hint { visible: !toolRow.modelData.option; text: toolRow.modelData.label }
                Option {
                    visible: !!toolRow.modelData.option
                    key: toolRow.modelData.option || ""
                    text: toolRow.modelData.label
                }
                Field {
                    id: prefix
                    objectName: "prefix_" + toolRow.modelData.id
                    Layout.preferredWidth: 90
                    horizontalAlignment: TextInput.AlignHCenter
                    Accessible.name: toolRow.modelData.label + " prefix"
                    text: Desktop.prefixes[toolRow.modelData.id]
                    onEditingFinished: {
                        const ok = Desktop.setPrefix(toolRow.modelData.id, text.trim())
                        message.text = ok ? "" : "Invalid or reserved prefix for " + toolRow.modelData.label
                        text = Qt.binding(() => Desktop.prefixes[toolRow.modelData.id])
                    }
                }
            }
        }
        Hint {
            id: message
            visible: !!text
            color: Caelestia.error
        }
        SettingsAction {
            text: "Reset prefixes"
            onClicked: {
                Desktop.setPreference("launcherPrefixes", null)
                message.text = ""
            }
            onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
        }
    }

    SettingsButton {
        id: aliases
        Layout.fillWidth: true
        text: "YACS action aliases"
        description: "Short names after " + Desktop.prefixes.actions
        glyph: Symbols.tune
        checkable: true
        trailingGlyph: checked ? Symbols.expand_less : Symbols.expand_more
        onActiveFocusChanged: if (activeFocus) root.revealRequested(aliases)
    }
    SettingsCard {
        visible: aliases.checked
        Layout.fillWidth: true
        Hint {
            id: aliasError
            visible: !!text
            color: Caelestia.error
        }
        Repeater {
            model: Actions.matching("")
            delegate: RowLayout {
                id: actionRow
                required property var modelData
                Layout.fillWidth: true
                Hint { text: actionRow.modelData.title }
                Field {
                    objectName: "actionAlias_" + actionRow.modelData.id
                    Layout.preferredWidth: 130
                    placeholderText: "Alias"
                    Accessible.name: actionRow.modelData.title + " alias"
                    maximumLength: 32
                    text: Desktop.actionAliases[actionRow.modelData.id] || ""
                    onEditingFinished: {
                        const key = actionRow.modelData.id
                        if (text === (Desktop.actionAliases[key] || "")) return
                        aliasError.text = Desktop.setAlias(key, text, true) ? ""
                            : "Alias already in use or reserved. Choose another name for " + actionRow.modelData.title + "."
                        text = Qt.binding(() => Desktop.actionAliases[key] || "")
                    }
                }
            }
        }
    }

    Heading { text: "Applications" }
    LaunchpadApps { id: catalog }
    SettingsCard {
        Layout.fillWidth: true
        Field {
            id: filter
            objectName: "appFilter"
            Layout.fillWidth: true
            placeholderText: "Find an app by name"
            Accessible.name: placeholderText
            onTextChanged: root.offset = 0
        }
        SettingsAction {
            text: "Hidden only"
            selected: root.hiddenOnly
            onClicked: { root.hiddenOnly = !root.hiddenOnly; root.offset = 0 }
            onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
        }
        Hint {
            text: catalog.loading ? "Loading apps…" : root.matches.length ? "Set a search alias or hide an app from the launcher." : "No matching apps."
        }
        Repeater {
            model: root.matches.slice(root.offset, root.offset + root.pageSize)
            delegate: ColumnLayout {
                id: appRow
                required property var modelData
                Layout.fillWidth: true
                Heading { text: appRow.modelData.name; elide: Text.ElideRight; textFormat: Text.PlainText }
                RowLayout {
                    Layout.fillWidth: true
                    Field {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 60
                        objectName: "alias_" + appRow.modelData.id
                        placeholderText: "Alias"
                        Accessible.name: appRow.modelData.name + " alias"
                        maximumLength: 64
                        text: Desktop.appAliases[appRow.modelData.id] || ""
                        onEditingFinished: {
                            if (text !== (Desktop.appAliases[appRow.modelData.id] || ""))
                                Desktop.setAlias(appRow.modelData.id, text)
                        }
                    }
                    SettingsAction {
                        Layout.preferredWidth: 90
                        objectName: "hide_" + appRow.modelData.id
                        text: Desktop.hiddenApps.includes(appRow.modelData.id) ? "Restore" : "Hide"
                        Accessible.name: text + " " + appRow.modelData.name
                        onClicked: Desktop.toggleHidden(appRow.modelData.id)
                        onActiveFocusChanged: if (activeFocus) root.revealRequested(this)
                    }
                }
            }
        }
        RowLayout {
            visible: root.matches.length > root.pageSize
            Layout.fillWidth: true
            SettingsAction {
                text: "Previous"
                Layout.preferredWidth: 96
                enabled: root.offset > 0
                onClicked: root.offset -= root.pageSize
            }
            Hint {
                horizontalAlignment: Text.AlignHCenter
                text: (root.offset / root.pageSize + 1) + " / " + Math.ceil(root.matches.length / root.pageSize)
            }
            SettingsAction {
                text: "Next"
                Layout.preferredWidth: 96
                enabled: root.offset + root.pageSize < root.matches.length
                onClicked: root.offset += root.pageSize
            }
        }
    }
    property bool hiddenOnly: false
    property int offset: 0
    readonly property int pageSize: 6
    readonly property var indexedApps: catalog.apps.map(app => ({ app, name: Apps.normalized(app.name) }))
        .sort((a, b) => a.app.name.localeCompare(b.app.name))
    readonly property var matches: {
        const term = Apps.normalized(filter.text.trim())
        const hidden = hiddenOnly ? new Set(Desktop.hiddenApps) : null
        return indexedApps.filter(row => (!hidden || hidden.has(row.app.id))
            && row.name.includes(term)).map(row => row.app)
    }
    onMatchesChanged: if (offset >= matches.length) offset = Math.max(0, Math.ceil(matches.length / pageSize) - 1) * pageSize
}
