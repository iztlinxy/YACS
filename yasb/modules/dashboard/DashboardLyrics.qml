pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "../../settings"
import "Lyrics.js" as Lyrics

Item {
    id: root
    required property string artist
    required property string title
    required property real seconds
    required property real duration
    readonly property string name: title.trim() ? Lyrics.filename(artist, title) : ""
    readonly property var localLines: {
        if (!name) return []
        for (const ext of [".lrc", ".txt"]) {
            const path = Desktop.lyricsFolder + "/" + name + ext
            if (!FileStore.exists(path)) continue
            const rows = Lyrics.parse(FileStore.read(path) || "", ext === ".lrc")
            if (rows.length) return rows
        }
        return []
    }
    readonly property string query: visible && name && artist.trim() && !localLines.length && Desktop.enabled("onlineLyrics")
        ? "https://lrclib.net/api/search?track_name=" + encodeURIComponent(title.trim())
            + "&artist_name=" + encodeURIComponent(artist.trim()) : ""
    property string pendingQuery: ""
    property bool failed: false
    property var matches: []
    property string status: ""
    readonly property var match: Lyrics.selectTrack(matches, artist, title, duration)
    readonly property var lines: localLines.length ? localLines : !match ? []
        : Lyrics.parse(match.syncedLyrics || match.plainLyrics || "", !!match.syncedLyrics)
    readonly property bool synced: lines.length > 0 && lines[0].time !== undefined

    function search() {
        debounce.stop()
        pendingQuery = ""
        if (job.running) job.kill()
        matches = []
        failed = false
        status = query ? "Searching LRCLIB…" : ""
        if (query) debounce.start()
    }
    function fail(message) {
        if (!pendingQuery || pendingQuery !== query) return
        pendingQuery = ""
        failed = true
        status = message
    }
    onQueryChanged: search()
    Component.onDestruction: if (job.running) job.kill()
    Timer {
        id: debounce
        interval: 450
        onTriggered: {
            if (!root.query) return
            if (job.running) { restart(); return }
            root.pendingQuery = root.query
            job.command = [Environment.value("SystemRoot") + "/System32/curl.exe",
                "-q", "--silent", "--show-error", "--fail", "--connect-timeout", "5",
                "--max-time", "12", "--retry", "1", "--retry-delay", "1",
                "--user-agent", "YACS/0.4.0 (https://github.com/iztlinxy/YACS)", root.query]
            job.run()
        }
    }
    Process {
        id: job
        timeout: 28000
        format: "json"
        encoding: "utf-8"
        onFinished: code => {
            if (!root.pendingQuery || root.pendingQuery !== root.query) return
            if (code !== 0) {
                root.fail(code === 28 ? "LRCLIB timed out." : code === 6 ? "Cannot resolve lrclib.net."
                    : "LRCLIB connection failed (" + code + ").")
                return
            }
            try {
                const data = JSON.parse(output)
                if (!Array.isArray(data)) throw new Error()
                root.matches = data
                root.pendingQuery = ""
                root.status = ""
            } catch (error) {
                root.fail("Unexpected response from LRCLIB.")
            }
        }
        onFailed: root.fail("Could not complete the LRCLIB search.")
    }

    DashboardButton {
        visible: root.failed
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 100
        text: "Retry"
        filled: true
        onClicked: root.search()
    }
    UiText {
        font.variableAxes: Typography.sansAxes
        anchors.centerIn: parent
        width: parent.width
        visible: !root.lines.length
        text: !root.name ? "No track playing" : root.status ? root.status
            : root.match?.instrumental ? "Instrumental"
            : "No lyrics found\nAdd a local file in Settings → Services"
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: 18
        color: Caelestia.muted
    }
    readonly property int currentLine: synced ? Lyrics.current(lines, seconds) : -1
    Column {
        visible: root.synced
        anchors.centerIn: parent
        width: parent.width
        spacing: 10
        UiText {
            width: parent.width
            font.variableAxes: Typography.sansAxes
            text: root.lines[root.currentLine]?.text || "♪"
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            font.pixelSize: 27
            font.weight: Font.DemiBold
            color: Caelestia.text
        }
        UiText {
            width: parent.width
            font.variableAxes: Typography.sansAxes
            text: root.lines[root.currentLine + 1]?.text || ""
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            font.pixelSize: 17
            color: Caelestia.muted
        }
    }
    ListView {
        id: view
        visible: !root.synced && root.lines.length > 0
        anchors.fill: parent
        clip: true
        spacing: 12
        model: visible ? root.lines : []
        onModelChanged: Qt.callLater(positionViewAtBeginning)
        delegate: UiText {
            font.variableAxes: Typography.sansAxes
            required property var modelData
            width: view.width
            text: modelData.text
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 20
            color: Caelestia.text
        }
    }
}
