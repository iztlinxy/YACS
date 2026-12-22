pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../components"
import "../../settings"

Column {
    id: root
    signal dismissed()
    property var pending: null
    readonly property int tileGap: 8
    readonly property real tileWidth: (width - tileGap) / 2
    PowerSession { id: session }
    Grid {
        columns: 2
        spacing: root.tileGap
        visible: !root.pending
        Repeater {
            model: [
                { action: "lock", label: "Lock", glyph: Symbols.lock },
                { action: "sleep", label: "Sleep", glyph: Symbols.bedtime },
                { action: "hibernate", label: "Hibernate", glyph: Symbols.mode_standby },
                { action: "signout", label: "Sign out", glyph: Symbols.logout },
                { action: "restart", label: "Restart", glyph: Symbols.restart_alt },
                { action: "shutdown", label: "Shut down", glyph: Symbols.power_settings_new }
            ]
            delegate: ActionTile {
                required property var modelData
                width: root.tileWidth
                glyph: modelData.glyph
                text: modelData.label
                danger: modelData.action === "shutdown"
                onClicked: root.pending = modelData
            }
        }
    }
    Row {
        spacing: root.tileGap
        visible: !!root.pending
        ActionTile { width: root.tileWidth; text: "Cancel"; glyph: Symbols.close; onClicked: root.pending = null }
        ActionTile {
            width: root.tileWidth
            text: "Confirm"
            glyph: Symbols.check
            selected: true
            onClicked: {
                if (!root.pending) return
                const action = root.pending.action
                root.dismissed()
                session.run(action)
            }
        }
    }
}
