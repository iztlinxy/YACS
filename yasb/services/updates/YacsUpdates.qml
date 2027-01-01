pragma Singleton

import QtQml
import Yasb
import "../../settings"
import "YacsRelease.js" as Release

QtObject {
    id: root

    readonly property string releasesUrl: "https://github.com/iztlinxy/YACS/releases"
    readonly property bool packageInstall: FileStore.exists(Qt.resolvedUrl("../../../.yacs-package.json").toString())
    readonly property string installedVersion: installed?.value ?? ""
    readonly property string latestVersion: latest?.version.value ?? ""
    readonly property bool includeBeta: Desktop.updateChannel === "beta"
        || (Desktop.updateChannel === "auto" && !!installed?.beta)
    readonly property var history: Release.releaseHistory(releases, includeBeta)
    readonly property bool checking: releaseCheck.running
    readonly property bool updateAvailable: !!installed && !!latest && Release.compareVersions(latest.version, installed) > 0
    readonly property string releaseUrl: latest ? releasesUrl + "/tag/" + latest.tag : releasesUrl
    readonly property string downloadUrl: {
        if (!updateAvailable) return ""
        const file = "YACS-" + latest.tag + ".zip"
        return [file, file + ".sha256"].every(name => latest.assets.some(asset => asset?.name === name && asset.state === "uploaded"))
            ? releasesUrl + "/download/" + latest.tag + "/" + file : ""
    }
    readonly property bool applying: startedAt > 0 || result?.state === "running"
    readonly property string updateMessage: result?.message ?? ""
    readonly property bool updateFailed: result?.state === "failed"
    property string error: ""
    property date checked

    property var installed: null
    property var releases: []
    readonly property var latest: history[0] ?? null
    property double startedAt: 0
    property var result: null

    readonly property Process updater: Process {
        format: "json"
        timeout: 10000
        onFinished: {
            const response = JSON.parse(output)
            if (response?.error || !response?.started) root.failStart(response?.error || "The update host did not confirm startup.")
            else root.readUpdateResult()
        }
        onFailed: message => root.failStart("Could not launch the update host: " + message)
    }
    readonly property Timer updateStatus: Timer {
        interval: 1000
        repeat: true
        running: root.applying
        onTriggered: root.readUpdateResult()
    }

    readonly property Process releaseCheck: Process {
        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden",
            "-Command", FileStore.read(Qt.resolvedUrl("Get-YacsReleases.ps1").toString())]
        format: "json"
        timeout: 65000
        onFinished: code => {
            // Process validated the JSON; parse its text to get JS arrays instead of QVariantLists.
            const response = JSON.parse(output)
            if (code !== 0) {
                if (!root.error) root.error = "The Windows release check could not read GitHub."
            } else if (response?.error) {
                root.error = response.error
            } else if (!Array.isArray(response?.releases)) {
                root.error = "The Windows release check returned an unreadable response."
            } else {
                root.releases = response.releases
                root.checked = new Date()
            }
        }
        onFailed: message => {
            root.error = /timeout|timed out/i.test(message)
                ? "The Windows release check did not finish in time."
                : "Could not run the Windows release check."
        }
    }
    Component.onCompleted: {
        readUpdateResult()
        check()
    }

    function configPath(): string {
        return FileStore.resolve(Qt.resolvedUrl("../../../").toString())
    }

    function normalizedPath(path: string): string {
        return path.replace(/\\/g, "/").replace(/\/+$/, "").toLowerCase()
    }

    function readUpdateResult() {
        const now = Date.now()
        let status = null
        try {
            const path = "%LOCALAPPDATA%/YASB/data/IztliDots/update-result.json"
            const data = JSON.parse(FileStore.read(path).replace(/^\uFEFF/, ""))
            if (typeof data?.root === "string" && normalizedPath(data.root) === normalizedPath(configPath())
                    && typeof data.message === "string" && ["running", "success", "failed"].includes(data.state)
                    && Number.isFinite(data.time) && data.time >= startedAt) status = data
        } catch (error) { }
        // A read failure after the first heartbeat is not a startup failure.
        // After a reload startedAt is zero, so age the last valid heartbeat too.
        if (!status && result?.state === "running") status = result
        if (status?.state === "running" && now - status.time > 360000)
            status = { state: "failed", message: "The update stopped reporting progress. Check the installation and its backup." }
        if (!status && startedAt && now - startedAt > 15000)
            status = { state: "failed", message: "Could not start the YACS updater." }
        if (status) {
            result = status
            if (status.state !== "running") startedAt = 0
        }
    }

    function applyUpdate() {
        if (applying || checking || !packageInstall || !downloadUrl) return
        const host = FileStore.resolve(Qt.resolvedUrl("UpdaterHost.exe").toString())
        if (!FileStore.exists(host)) { failStart("The compiled update host is missing. Re-extract the complete YACS release ZIP."); return }
        updater.command = [host, "--root", configPath(), "--tag", latest.tag,
            "--result", FileStore.resolve("%LOCALAPPDATA%/YASB/data/IztliDots/update-result.json")]
        startedAt = Date.now()
        result = { message: "Starting the YACS updater…" }
        updater.run()
    }

    function failStart(message: string) {
        startedAt = 0
        result = { state: "failed", message: message }
    }

    function readInstalledVersion(): var {
        try {
            const file = Qt.resolvedUrl("../../../version.json").toString()
            const manifest = JSON.parse(FileStore.read(file).replace(/^\uFEFF/, ""))
            return manifest?.name === "YACS" ? Release.parseVersion(manifest.version) : null
        } catch (error) {
            return null
        }
    }

    function check() {
        if (checking || applying) return
        const version = readInstalledVersion()
        if (installed?.beta && !version?.beta) releases = []
        installed = version
        error = ""
        releaseCheck.run()
    }

    function setChannel(channel: string) {
        if (checking || applying) return
        Desktop.setUpdateChannel(channel)
    }
}
