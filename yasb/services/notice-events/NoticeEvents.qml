pragma Singleton

import QtQml
import Yasb
import "../" as Services
import "../../settings"

QtObject {
    id: root
    property bool initialized: false
    property var states: ({})
    property var seen: ({})
    property bool notificationsReady: false
    property string recordingState: ""
    property bool recordingRequested: false
    readonly property NotificationCenter notifications: NotificationCenter {
        onNotificationsChanged: root.syncNotifications()
        onDoNotDisturbChanged: if (doNotDisturb) Services.Notices.silenceApplications()
    }
    readonly property DoNotDisturb focusMode: DoNotDisturb { onStatusChanged: root.syncFocus() }
    readonly property GlazewmBindingModes bindingMode: GlazewmBindingModes {
        onBindingModeChanged: root.syncBinding()
        onConnectionChanged: root.syncBinding()
    }
    readonly property Timer startup: Timer {
        interval: 1500
        running: true
        onTriggered: {
            root.syncNotifications()
            root.syncFocus()
            root.syncBinding()
            root.syncPower()
            root.syncAwake()
            root.syncRecording()
            root.syncTheme()
            root.initialized = true
        }
    }
    Component.onCompleted: notifications.refresh()

    function changed(key: string, value: var): bool {
        const previous = states[key]
        const next = Object.assign({}, states)
        next[key] = value
        states = next
        return initialized && previous !== undefined && previous !== value
    }
    function syncNotifications() {
        if (!notifications.allowed) return
        const next = {}
        for (const item of notifications.notifications) {
            const key = String(item.id)
            const signature = JSON.stringify([item.title, item.body, item.time])
            next[key] = signature
            if (!initialized || !notificationsReady || seen[key] === signature || focusMode.active || notifications.doNotDisturb) continue
            Services.Notices.post(item.title || item.appName || "Notification", item.body || "", Symbols.notifications,
                { key: "windows:" + key, origin: "windows", externalId: item.id, source: item.appName || "Windows", icon: item.icon || "", time: item.time })
        }
        seen = next
        notificationsReady = true
    }
    function syncFocus() {
        if (!focusMode.available) return
        if (focusMode.active) Services.Notices.silenceApplications()
        if (changed("focus", focusMode.active)) Services.Notices.post(focusMode.active ? "Do not disturb enabled" : "Do not disturb disabled",
            focusMode.active ? "App notification banners are silenced." : "App notification banners are allowed.", Symbols.do_not_disturb_on, { key: "focus" })
    }
    function syncBinding() {
        if (!bindingMode.connected) return
        const mode = bindingMode.active ? bindingMode.displayName || bindingMode.name : ""
        if (changed("binding", mode)) Services.Notices.post("Mode changed", mode ? mode + " mode enabled." : "Normal keybindings restored.",
            /resize/i.test(mode) ? Symbols.crop : Symbols.tune, { key: "binding" })
    }
    function syncPower() {
        if (!PowerPlans.activeId) return
        if (changed("power", PowerPlans.activeId)) {
            const plan = PowerPlans.plans.find(item => item.id === PowerPlans.activeId)
            Services.Notices.post("Power profile changed", plan?.name || "The active power profile was updated.", Symbols.balance, { key: "power" })
        }
    }
    function syncAwake() {
        const active = Services.Utilities.awake.running
        if (changed("awake", active)) Services.Notices.post(active ? "Keep awake enabled" : "Keep awake disabled",
            active ? "Screen and computer will stay awake for one hour." : "Normal sleep settings restored.", Symbols.lightbulb, { key: "awake" })
    }
    function syncTheme() {
        const dark = Desktop.enabled("darkTheme")
        if (changed("theme", dark)) Services.Notices.post(dark ? "Dark theme enabled" : "Light theme enabled",
            "The desktop appearance has been updated.", Symbols.palette, { key: "theme" })
    }
    function syncRecording() {
        const recorder = Services.Utilities.recorder
        if (!recorder.connected) { recordingState = ""; return }
        const state = recorder.recording.active ? (recorder.recording.paused ? "paused" : "recording") : "stopped"
        const previous = recordingState
        recordingState = state
        if (!initialized || state === previous || (!previous && !recordingRequested)) return
        if (state === "recording") {
            recordingRequested = false
            Services.Notices.post(previous === "paused" ? "Recording resumed" : "Recording started", "Recording…", Symbols.radio_button_checked, { key: "recording" })
        } else if (state === "paused") Services.Notices.post("Recording paused", "The recording is paused.", Symbols.pause, { key: "recording" })
        else if (previous && previous !== "stopped") Services.Notices.post("Recording stopped", "Recording finished.", Symbols.stop, { key: "recording" })
    }
    function syncRecordingError() {
        const message = Services.Utilities.obsStartMessage
        if (!initialized || !/not found|could not|did not confirm|connect to/i.test(message)) return
        recordingRequested = false
        Services.Notices.post("Recording unavailable", message, Symbols.screen_record, { key: "recording" })
    }
    function activate(item: var) {
        if (item?.origin === "windows" && item.externalId !== null) notifications.activate(item.externalId)
        Services.Notices.dismiss()
    }
    readonly property Connections powerChanges: Connections {
        target: PowerPlans
        function onChanged() { root.syncPower() }
    }
    readonly property Connections awakeChanges: Connections {
        target: Services.Utilities.awake
        function onRunningChanged() { root.syncAwake() }
        function onFailed(message: string) {
            if (root.initialized && message !== "Stopped") Services.Notices.post("Keep awake unavailable", "Could not keep the computer awake.", Symbols.lightbulb, { key: "awake" })
        }
    }
    readonly property Connections recorderChanges: Connections {
        target: Services.Utilities.recorder
        function onObsChanged() { root.syncRecording() }
    }
    readonly property Connections recordingRequests: Connections {
        target: Services.Utilities
        function onObsStartingChanged() { if (Services.Utilities.obsStarting) root.recordingRequested = true }
        function onObsStartMessageChanged() { root.syncRecordingError() }
        function onAreaRecorderOpened() {
            if (root.initialized) Services.Notices.post("Area recording", "Select an area and press Record in Snipping Tool.", Symbols.crop, { key: "recording" })
        }
    }
    readonly property Connections themeChanges: Connections {
        target: Desktop
        function onOverridesChanged() { root.syncTheme() }
    }
}
