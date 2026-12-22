pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import "../../settings"
import "ShortcutCatalog.js" as Catalog

Window {
    id: root
    required property Item owner
    readonly property int columnCount: width >= 1040 ? 3 : width >= 680 ? 2 : 1
    readonly property var groups: filteredGroups(search.text, sourceMenu.currentText)
    readonly property var columns: distribute(groups, columnCount)
    readonly property var arrows: ({left: "←", right: "→", up: "↑", down: "↓", enter: "Enter", escape: "Esc"})

    title: "YACS Keyboard Shortcuts"
    transientParent: null
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    screen: Application.screens.find(display => display.name === owner.Screen.name) ?? null
    width: Math.max(1, Math.min(1216, owner.Screen.width - 48))
    height: Math.max(1, Math.min(756, owner.Screen.height - 72))
    x: owner.Screen.virtualX + Math.round((owner.Screen.width - width) / 2)
    y: owner.Screen.virtualY + Math.round((owner.Screen.height - height) / 2)

    WindowList { id: windows }
    function takeFocus() {
        windows.takeFocus(root)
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

    onGroupsChanged: if (scroll) scroll.contentY = 0
    Shortcut { sequence: "Escape"; onActivated: root.close() }
    Shortcut { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Caelestia.surface
        border.color: Caelestia.divider

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            GridLayout {
                Layout.fillWidth: true
                Layout.margins: 12
                columns: root.columnCount > 1 ? 4 : 3
                columnSpacing: 10
                rowSpacing: 8

                ShortcutText {
                    Layout.fillWidth: true
                    Layout.columnSpan: root.columnCount > 1 ? 1 : 3
                    text: "Keyboard shortcuts"
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: Caelestia.text
                    Accessible.role: Accessible.Heading
                }
                TextField {
                    id: search
                    objectName: "shortcutSearch"
                    Layout.fillWidth: root.columnCount === 1
                    Layout.preferredWidth: 280
                    Layout.preferredHeight: 32
                    placeholderText: "Filter by key or command"
                    Accessible.name: placeholderText
                    color: Caelestia.text
                    placeholderTextColor: Caelestia.muted
                    selectionColor: Caelestia.primary
                    selectedTextColor: Caelestia.primaryInk
                    font.family: Typography.sans
                    font.pixelSize: 13
                    background: Rectangle {
                        radius: 4
                        color: Caelestia.card
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: search.activeFocus ? 2 : 1
                            color: search.activeFocus ? Caelestia.primary : Caelestia.divider
                        }
                    }
                }
                ComboBox {
                    id: sourceMenu
                    Layout.preferredWidth: 104
                    Layout.preferredHeight: 32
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
                    rightPadding: 24
                    indicator: MaterialIcon {
                        x: sourceMenu.width - width - 6
                        y: Math.round((sourceMenu.height - height) / 2)
                        text: Symbols.expand_more
                        color: Caelestia.muted
                        font.pixelSize: 16
                    }
                    background: Rectangle {
                        radius: 4
                        color: sourceMenu.hovered ? Caelestia.high : Caelestia.card
                        border.color: sourceMenu.visualFocus ? Caelestia.primary : Caelestia.divider
                    }
                }
                Button {
                    id: closeButton
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    text: "×"
                    Accessible.name: "Close keyboard shortcuts"
                    font.pixelSize: 20
                    palette.buttonText: Caelestia.text
                    onClicked: root.close()
                    background: Rectangle {
                        radius: 4
                        color: closeButton.hovered ? Caelestia.high : "transparent"
                        border.color: closeButton.visualFocus ? Caelestia.primary : "transparent"
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Caelestia.divider
            }

            Flickable {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: groupColumns.implicitHeight + 24
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                RowLayout {
                    id: groupColumns
                    x: 12
                    y: 12
                    width: scroll.width - 28
                    spacing: 18

                    Repeater {
                        model: root.columns
                        delegate: ColumnLayout {
                            id: groupColumn
                            required property var modelData
                            Layout.alignment: Qt.AlignTop
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.minimumWidth: 0
                            spacing: 14

                            Repeater {
                                model: groupColumn.modelData.groups
                                delegate: ColumnLayout {
                                    id: section
                                    required property var modelData
                                    Layout.fillWidth: true
                                    spacing: 3

                                    ShortcutText {
                                        Layout.fillWidth: true
                                        text: section.modelData.title
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        color: Caelestia.primary
                                        Accessible.role: Accessible.Heading
                                    }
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
                ShortcutText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 32
                    visible: root.groups.length === 0
                    text: "No matching shortcuts."
                    color: Caelestia.muted
                }
            }
        }
    }

    component ShortcutText: Text {
        font.family: Typography.sans
        font.variableAxes: Typography.sansAxes
    }

    component ShortcutRow: Rectangle {
        id: shortcut
        required property var entry
        implicitHeight: entry.mode === "resize" ? resizeDetails.implicitHeight + 8 : Math.max(28, row.implicitHeight + 4)
        radius: 4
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
