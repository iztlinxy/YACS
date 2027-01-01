pragma Singleton

import QtQml
import Yasb

QtObject {
    id: root
    property var obsConfig: readObsConfig()
    property string obsStartMessage: ""
    property bool waitingForObs: false
    readonly property bool obsStarting: obsLauncher.running || obsStartWait.running
    signal areaRecorderOpened()

    // Keep only one request alive across monitors and panel closures.
    readonly property Process awake: Process {
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
                  "-Command", FileStore.read(Qt.resolvedUrl("Keep-Awake.ps1").toString())]
        timeout: 3610000
        Component.onDestruction: if (running) kill()
    }
    readonly property Process snippingTool: Process {
        command: ["SnippingTool.exe"]
        onRunningChanged: if (running) root.areaRecorderOpened()
    }
    readonly property ObsStudio recorder: ObsStudio {
        host: "127.0.0.1"
        port: {
            const value = root.obsConfig.server_port
            return Number.isInteger(value) && value > 0 && value <= 65535 ? value : 4455
        }
        password: Environment.value("OBS_PASSWORD")
            || (typeof root.obsConfig.server_password === "string" ? root.obsConfig.server_password : "")
    }
    readonly property Process obsLauncher: Process {
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command",
                  FileStore.read(Qt.resolvedUrl("recording/Start-ObsRecording.ps1").toString())]
        timeout: 5000
        onFinished: code => {
            switch (code) {
            case 0:
                // Starting the process does not confirm that OBS started capturing.
                if (!root.recorder.connected || !root.recorder.recording.active) {
                    root.obsStartMessage = "Waiting for OBS to confirm recording…"
                    root.obsStartWait.restart()
                }
                root.obsConfigRefresh.restart()
                break
            case 2:
                if (root.recorder.connected) root.requestObsStart()
                else {
                    root.waitingForObs = true
                    root.obsStartWait.restart()
                }
                break
            case 3:
                root.obsStartMessage = "OBS Studio was not found."
                break
            default:
                root.obsStartMessage = "Could not start OBS Studio."
                break
            }
        }
        onFailed: root.obsStartMessage = "Could not start OBS Studio."
    }
    readonly property Timer obsConfigRefresh: Timer {
        interval: 2000
        onTriggered: root.obsConfig = root.readObsConfig()
    }
    readonly property Timer obsStartWait: Timer {
        interval: 5000
        onTriggered: {
            root.obsStartMessage = root.waitingForObs ? "Connect to the OBS WebSocket server."
                : "OBS did not confirm recording. Check OBS before trying again."
            root.waitingForObs = false
        }
    }
    readonly property Connections obsChanges: Connections {
        target: root.recorder
        function onObsChanged() {
            if (!root.recorder.connected) return
            if (root.recorder.recording.active) {
                root.waitingForObs = false
                root.obsStartMessage = ""
                root.obsStartWait.stop()
            } else if (root.waitingForObs) {
                root.waitingForObs = false
                root.requestObsStart()
            }
        }
    }

    function readObsConfig(): var {
        const data = FileStore.read("%APPDATA%/obs-studio/plugin_config/obs-websocket/config.json")
        if (!data) return {}
        try {
            const config = JSON.parse(data)
            return config && typeof config === "object" ? config : {}
        } catch (error) {
            return {}
        }
    }

    function requestObsStart() {
        if (recorder.recording.active) return
        obsStartWait.restart()
        recorder.toggleRecord()
    }

    function startObsRecording() {
        if (obsStarting) return
        obsStartMessage = ""
        obsConfig = readObsConfig()
        if (recorder.connected) requestObsStart()
        else obsLauncher.run()
    }

    function openScreenRecorder() {
        if (Qt.openUrlExternally("ms-screenclip://capture/video?user-agent=IztliDots")) areaRecorderOpened()
        else snippingTool.start()
    }
}
