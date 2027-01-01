pragma Singleton

import QtQml
import "../../settings"

QtObject {
    id: root
    readonly property bool enabled: Desktop.enabled("eventBanners")
    property var current: null
    property var pending: []
    property bool paused: false
    property int sequence: 0
    readonly property int duration: 5000
    onEnabledChanged: if (!enabled) clear()

    readonly property Timer expiry: Timer {
        interval: root.duration
        running: root.enabled && !!root.current && !root.paused
        onTriggered: root.dismiss()
    }

    function post(title, body, glyph, options = {}) {
        if (!enabled || !String(title ?? "").trim()) return
        const item = { id: ++sequence, title: String(title), body: String(body ?? ""), glyph: glyph || Symbols.notifications,
            key: options.key || "", icon: options.icon || "", source: options.source || "YACS", time: options.time || Date.now(),
            externalId: options.externalId ?? null, origin: options.origin || "local" }
        if (!current || (item.key && item.key === current.key)) {
            current = item
            expiry.restart()
            if (paused) expiry.stop()
        } else {
            pending = pending.filter(queued => !item.key || queued.key !== item.key).concat([item]).slice(-5)
        }
    }
    function dismiss() {
        expiry.stop()
        const next = pending[0] ?? null
        pending = pending.slice(1)
        // Replacing the card under a stationary pointer sends no new hover event.
        current = next
        if (!current) paused = false
        else if (!paused) expiry.restart()
    }
    function clear() {
        expiry.stop()
        pending = []
        current = null
        paused = false
    }
    function silenceApplications() {
        pending = pending.filter(item => item.origin !== "windows")
        if (current?.origin === "windows") dismiss()
    }
}
