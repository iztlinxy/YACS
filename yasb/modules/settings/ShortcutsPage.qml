pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"
import "../shortcuts/ShortcutCatalog.js" as Catalog

ColumnLayout {
    id: root
    signal revealRequested(Item item)
    readonly property int columnCount: width >= 1100 ? 3 : width >= 720 ? 2 : 1
    readonly property var groups: filteredGroups(search.text, sourceMenu.currentText)
    readonly property var columns: distribute(groups, columnCount)
    readonly property var arrows: ({left: "←", right: "→", up: "↑", down: "↓", enter: "Enter", escape: "Esc"})
    spacing: 18

    function focusSearch() {
        search.forceActiveFocus()
    }

    function keyLabel(key: string): string {
        return arrows[key] ?? key.charAt(0).toUpperCase() + key.slice(1)
    }

    function filteredGroups(queryText: string, source: string): var {
        const query = queryText.trim().toLowerCase()
        const chordQuery = /^(?:[\w←→↑↓]+\s*\+\s*)+[\w←→↑↓]+$/.test(query)
            ? query.replace(/\s*\+\s*/g, "+") : ""
        const terms = query.split(/\s+/).filter(Boolean)
        const groupsByTitle = new Map()
        const firstGroups = ["YASB · Desktop", "GlazeWM · Window focus",
            "GlazeWM · Move windows", "GlazeWM · Resize mode"]
        for (const entry of Catalog.entries) {
            if (source !== "All apps" && entry.source !== source) continue
            const keys = entry.keys.join("+").split("+")
            const keyLabels = keys.map(key => root.keyLabel(key))
            const text = [entry.source, entry.group, entry.description, entry.mode === "resize" ? "alt+r" : "", ...entry.commands,
                ...keys, ...keyLabels].join(" ").toLowerCase()
            if (chordQuery) {
                if (entry.mode === "resize" && chordQuery === "alt+r") {
                    // Include the actions available after entering resize mode.
                } else
                if (!entry.keys.some(chord => {
                    const labels = chord.split("+").map(key => root.keyLabel(key).toLowerCase()).join("+")
                    return chord === chordQuery || chord.startsWith(chordQuery + "+")
                        || labels === chordQuery || labels.startsWith(chordQuery + "+")
                })) continue
            } else if (!terms.every(term => text.includes(term))) continue

            const heading = entry.source === entry.group ? entry.group : entry.source + " · " + entry.group
            if (!groupsByTitle.has(heading)) {
                const position = firstGroups.indexOf(heading)
                const order = position >= 0 ? position : firstGroups.length + groupsByTitle.size
                groupsByTitle.set(heading, {title: heading, order: order, entries: []})
            }
            const entries = groupsByTitle.get(heading).entries
            if (entry.group === "Resize mode" && entry.mode === "global")
                entries.unshift(entry)
            else
                entries.push(entry)
        }
        return Array.from(groupsByTitle.values()).sort((left, right) => left.order - right.order)
    }

    function distribute(groups: var, count: int): var {
        const columns = Array.from({length: count}, () => ({groups: [], rows: 0}))
        for (const group of groups) {
            const column = columns.reduce((shortest, candidate) => candidate.rows < shortest.rows ? candidate : shortest)
            column.groups.push(group)
            column.rows += 2 + group.entries.reduce((rows, entry) => rows
                + (entry.mode === "resize" ? 1 : entry.keys.length), 0)
        }
        return columns
    }

    onGroupsChanged: if (search) root.revealRequested(search)
    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.visible && !!root.Window.window?.visible
        onActivated: root.focusSearch()
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width < 380 ? 1 : 2
        columnSpacing: 10
        rowSpacing: 8

        TextField {
            id: search
            objectName: "shortcutSearch"
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.preferredHeight: 40
            placeholderText: "Filter by key or command"
            Accessible.name: placeholderText
            leftPadding: 36
            rightPadding: 36
            color: Caelestia.text
            placeholderTextColor: Caelestia.muted
            selectionColor: Caelestia.primary
            selectedTextColor: Caelestia.primaryInk
            font.family: Typography.sans
            font.pixelSize: 13
            background: Rectangle {
                radius: 20
                color: Caelestia.high
                border.width: search.activeFocus ? 1 : 0
                border.color: Caelestia.primary
            }
            MaterialIcon {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                text: Symbols.search
                font.pixelSize: 16
                color: Caelestia.muted
            }
            SettingsAction {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                visible: search.text.length > 0
                text: "Clear shortcut search"
                glyph: Symbols.close
                iconOnly: true
                onClicked: {
                    search.clear()
                    root.focusSearch()
                }
            }
            onActiveFocusChanged: if (activeFocus) root.revealRequested(search)
        }
        ComboBox {
            id: sourceMenu
            objectName: "shortcutSource"
            Layout.fillWidth: root.width < 380
            Layout.preferredWidth: 140
            Layout.preferredHeight: 40
            model: ["All apps", "YASB", "GlazeWM"]
            Accessible.name: "Filter by application"
            font.family: Typography.sans
            font.pixelSize: 13
            palette.buttonText: Caelestia.text
            palette.text: Caelestia.text
            palette.window: Caelestia.low
            palette.base: Caelestia.low
            palette.highlight: Caelestia.primaryContainer
            palette.highlightedText: Caelestia.text
            rightPadding: 28
            indicator: MaterialIcon {
                x: sourceMenu.width - width - 10
                anchors.verticalCenter: parent.verticalCenter
                text: Symbols.expand_more
                color: Caelestia.muted
                font.pixelSize: 18
            }
            background: Rectangle {
                radius: 16
                color: sourceMenu.hovered ? Caelestia.highest : Caelestia.high
                border.width: sourceMenu.visualFocus ? 1 : 0
                border.color: Caelestia.primary
            }
            onActiveFocusChanged: if (activeFocus) root.revealRequested(sourceMenu)
        }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: root.groups.length > 0
        spacing: 16

        Repeater {
            model: root.columns
            delegate: ColumnLayout {
                id: groupColumn
                required property var modelData
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                spacing: 18

                Repeater {
                    model: groupColumn.modelData.groups
                    delegate: ColumnLayout {
                        id: section
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        ShortcutText {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            text: section.modelData.title
                            font.pixelSize: 13
                            color: Caelestia.muted
                            wrapMode: Text.WordWrap
                            Accessible.role: Accessible.Heading
                        }
                        SettingsCard {
                            Layout.fillWidth: true
                            Repeater {
                                model: section.modelData.entries
                                delegate: ShortcutRow {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    entry: modelData
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    SettingsCard {
        Layout.fillWidth: true
        visible: root.groups.length === 0
        ShortcutText {
            Layout.fillWidth: true
            text: "No matching shortcuts."
            font.pixelSize: 14
            color: Caelestia.muted
            wrapMode: Text.WordWrap
        }
    }

    component ShortcutText: Text {
        font.family: Typography.sans
        font.variableAxes: Typography.sansAxes
    }

    component ShortcutRow: Rectangle {
        id: shortcut
        required property var entry
        Accessible.role: Accessible.StaticText
        Accessible.name: entry.keys.join(" or ") + ". " + entry.description
        implicitHeight: entry.mode === "resize" ? resizeDetails.implicitHeight + 8 : Math.max(28, row.implicitHeight + 4)
        radius: 12
        color: hover.hovered ? Caelestia.low : "transparent"
        HoverHandler { id: hover }
        ColumnLayout {
            id: resizeDetails
            visible: shortcut.entry.mode === "resize"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 4
            spacing: 2
            ShortcutText {
                Layout.fillWidth: true
                text: "Alt + R → " + shortcut.entry.keys.map(key => root.keyLabel(key)).join(" / ")
                font.pixelSize: 13
                font.weight: Font.DemiBold
                color: Caelestia.primary
            }
            ShortcutText {
                Layout.fillWidth: true
                text: shortcut.entry.description
                font.pixelSize: 13
                color: Caelestia.text
                wrapMode: Text.Wrap
            }
        }
        RowLayout {
            id: row
            visible: shortcut.entry.mode !== "resize"
            anchors.fill: parent
            anchors.margins: 2
            spacing: 8

            Flow {
                id: keyBindings
                Layout.preferredWidth: Math.min(124, shortcut.width * 0.43)
                spacing: 3
                Repeater {
                    model: shortcut.entry.keys
                    delegate: Row {
                        id: chord
                        required property int index
                        required property string modelData
                        width: shortcut.entry.mode === "resize" ? implicitWidth : keyBindings.width
                        spacing: 3
                        ShortcutText {
                            visible: shortcut.entry.mode === "resize" && chord.index > 0
                            height: 22
                            verticalAlignment: Text.AlignVCenter
                            text: "or"
                            color: Caelestia.muted
                            font.pixelSize: 11
                        }
                        Repeater {
                            model: chord.modelData.split("+")
                            delegate: Rectangle {
                                required property string modelData
                                implicitWidth: Math.max(22, keyText.implicitWidth + 10)
                                implicitHeight: 22
                                radius: 4
                                color: Caelestia.high
                                border.color: Caelestia.divider
                                ShortcutText {
                                    id: keyText
                                    anchors.centerIn: parent
                                    text: root.keyLabel(parent.modelData)
                                    font.pixelSize: 12
                                    color: Caelestia.text
                                }
                            }
                        }
                    }
                }
            }
            ShortcutText {
                Layout.fillWidth: true
                text: shortcut.entry.description
                font.pixelSize: 13
                color: Caelestia.text
                wrapMode: Text.Wrap
            }
        }
    }
}
