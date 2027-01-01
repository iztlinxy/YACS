pragma Singleton

import QtQml
import Yasb

QtObject {
    id: root
    property var configuredNames: []
    property string lastConfig: ""
    readonly property bool connected: connection.connected
    readonly property var workspaces: {
        const active = connected ? connection.workspaces ?? [] : []
        const live = new Map(active.map(item => [item.name, item]))
        const names = Array.from(new Set(configuredNames.concat(active.map(item => item.name))))
        names.sort((a, b) => a.localeCompare(b, undefined, { numeric: true }))
        return names.map(name => live.get(name) || {
            name: name, displayName: "", focused: false, displayed: false,
            windowCount: 0, status: "empty", icons: []
        })
    }
    readonly property GlazewmWorkspaceList connection: GlazewmWorkspaceList {
        monitorExclusive: false
        appIcons: ({
            enabledPopulated: true,
            enabledActive: true,
            enabledFocused: true,
            maxIcons: 0,
            hideDuplicates: true,
            hideFloating: false
        })
    }
    readonly property Timer refreshTimer: Timer {
        interval: 5000; running: true; repeat: true
        onTriggered: root.refreshConfig()
    }
    readonly property Process focusCommand: Process { timeout: 3000 }
    Component.onCompleted: refreshConfig()

    function refreshConfig() {
        const candidates = [Environment.value("GLAZEWM_CONFIG_PATH"),
            Qt.resolvedUrl("../../../glazewm/config.yaml").toString(),
            "~/.glzr/glazewm/config.yaml"]
        const file = candidates.find(path => path && FileStore.exists(path))
        if (!file) return
        const config = FileStore.read(file)
        if (!config || config === lastConfig) return
        lastConfig = config
        const names = []
        let inside = false
        let listIndent = -1
        let fieldIndent = -1
        // Track direct fields of block sequence entries, ignoring any nested lists.
        for (const line of config.replace(/^\uFEFF/, "").split(/\r?\n/)) {
            if (/^\s*(?:#|$)/.test(line)) continue
            if (/^workspaces:\s*(?:#.*)?$/.test(line)) { inside = true; continue }
            if (!inside) continue
            const indent = line.search(/\S/)
            const entry = line.match(/^\s*-(?:\s+|$)/)
            let field = line.slice(indent)
            if (entry) {
                if (listIndent < 0) listIndent = indent
                if (indent !== listIndent) continue
                field = line.slice(entry[0].length)
                fieldIndent = field && !field.startsWith("#") ? entry[0].length : -1
            } else {
                if (!indent) break
                if (listIndent < 0 || indent <= listIndent) continue
                if (fieldIndent < 0) fieldIndent = indent
                if (indent !== fieldIndent) continue
            }
            const match = field.match(/^name:\s+("(?:\\.|[^"\\])*"|'(?:''|[^'])*'|[^#\r\n]+)/)
            if (!match) continue
            const value = match[1].trim()
            let name = value
            if (value.startsWith('"')) {
                try { name = JSON.parse(value) } catch (error) { continue }
            } else if (value.startsWith("'")) name = value.slice(1, -1).replace(/''/g, "'")
            if (String(name).length) names.push(String(name))
        }
        if (JSON.stringify(names) !== JSON.stringify(configuredNames)) {
            configuredNames = names
            console.info("GlazeWM catalog loaded", names.length, "configured workspaces")
        }
    }
    function activateWorkspace(name) {
        if (!connected || !name) return
        if (!connection.workspaces) return
        if (connection.workspaces.some(item => item.name === name)) connection.activateWorkspace(name)
        else if (configuredNames.includes(name) && !focusCommand.running) {
            // Dormant workspaces are not in IPC's list yet; focusing by name creates them.
            focusCommand.command = ["glazewm.exe", "command", "focus", "--workspace", name]
            focusCommand.run()
        }
    }
    function step(direction) {
        if (!connected || workspaces.length === 0) return
        let index = workspaces.findIndex(item => item.focused)
        if (index < 0) index = workspaces.findIndex(item => item.displayed)
        if (index < 0 && direction < 0) index = 0
        const next = (index + direction + workspaces.length) % workspaces.length
        activateWorkspace(workspaces[next].name)
    }
}
