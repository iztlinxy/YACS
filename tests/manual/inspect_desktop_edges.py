"""Inspect desktop edge cases with test doubles. Print observations, not pass/fail."""
import json
import shutil
import sys
import tempfile
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "desktop"))
from desktop_support import QQmlComponent, QUrl, QTest, YASB, copy_service, wallhaven_engine


def inspect(folder):
    engine = wallhaven_engine(folder)
    root = Path(folder)
    for name in ("YacsUpdates", "Notices", "WorkspaceCatalog", "Utilities"):
        copy_service(folder, name)
    launcher = root / "modules/launcher"
    shutil.copy(YASB / "modules/launcher/Apps.js", launcher)
    module = root / "Yasb"
    with (module / "qmldir").open("a") as file:
        file.write("singleton Environment 1.0 Environment.qml\n")
        file.write("GlazewmWorkspaceList 1.0 GlazewmWorkspaceList.qml\n")
        file.write("ObsStudio 1.0 ObsStudio.qml\n")
    (module / "ObsStudio.qml").write_text('''import QtQml
QtObject {
    property string host
    property int port
    property string password
    property bool connected: false
    property var recording: ({active:false})
    property int toggles: 0
    function toggleRecord() { toggles++ }
    signal obsChanged()
}
''')
    (module / "Environment.qml").write_text('''pragma Singleton
import QtQml
QtObject { function value(key) { return "" } }
''')
    (module / "GlazewmWorkspaceList.qml").write_text('''import QtQml
QtObject {
    property var workspaces: []
    property string activated: ""
    function activateWorkspace(name) { activated = name }
    property bool connected: false
    property bool monitorExclusive
    property var appIcons
}
''')
    component = QQmlComponent(engine)
    component.setData(b'''import QtQuick
import Yasb
import "services"
import "settings"
import "modules/launcher/Actions.js" as Actions
import "modules/launcher/Apps.js" as Apps
Item {
    property var updates: YacsUpdates
    property var notices: Notices
    property var wall: Wallhaven
    property var utilities: Utilities
    property var prefs: Desktop
    property var store: FileStore
    property var catalog: WorkspaceCatalog
    property QtObject secondFrame: QtObject { property var catalog: WorkspaceCatalog }
    function action(q) { return Actions.matching(q, Desktop.actionAliases).map(a => a.id) }
    function search() {
        const index = Apps.catalog([{id:"a", name:"Test"}], [], [], Desktop.appAliases, {})
        return Apps.results(index, "test", true, 40).length
    }
}''', QUrl.fromLocalFile(str(root / "probe.qml")))
    obj = component.create()
    if obj is None:
        raise RuntimeError(component.errorString())
    engine.globalObject().setProperty("x", engine.newQObject(obj))

    def evaluate(code):
        result = engine.evaluate(code)
        if result.isError():
            raise RuntimeError(result.toString())
        return result.toVariant()

    observations = {}
    observations["invalidStoredAlias"] = evaluate("""
        x.prefs.overrides = {appAliases:{a:42}}
        let outcome
        try { outcome = x.search() } catch (e) { outcome = String(e) }
        x.prefs.overrides = {}
        outcome
    """)
    observations["obsProcessWithoutConfirmation"] = evaluate("""
        x.utilities.startObsRecording()
        x.utilities.obsLauncher.complete("")
        ;({message:x.utilities.obsStartMessage, starting:x.utilities.obsStarting,
           timeout:x.utilities.obsStartWait.running, active:x.utilities.recorder.recording.active})
    """)
    observations["obsConfirmation"] = evaluate("""
        const service = x.utilities
        service.startObsRecording()
        const duplicate = service.obsLauncher.running
        service.recorder.connected = true
        service.recorder.recording = {active:true}
        service.recorder.obsChanged()
        ;[duplicate, service.obsStarting, service.obsStartMessage]
    """)
    evaluate("""
        x.utilities.recorder.connected = false
        x.utilities.recorder.recording = {active:false}
        x.utilities.startObsRecording()
        x.utilities.obsLauncher.complete("")
        x.utilities.obsStartWait.interval = 10
    """)
    QTest.qWait(80)
    observations["obsTimeout"] = evaluate("""
        [x.utilities.obsStarting, x.utilities.obsStartMessage]
    """)
    observations["obsReconnect"] = evaluate("""
        const obs = x.utilities
        obs.startObsRecording()
        obs.obsLauncher.running = false
        obs.obsLauncher.finished(2)
        const waiting = obs.waitingForObs && obs.obsStarting
        obs.recorder.connected = true
        obs.recorder.obsChanged()
        obs.recorder.obsChanged()
        obs.startObsRecording()
        obs.recorder.recording = {active:true}
        obs.recorder.obsChanged()
        ;[waiting, obs.recorder.toggles, obs.waitingForObs, obs.obsStarting, obs.obsStartMessage]
    """)
    observations["reservedAlias"] = evaluate("""
        x.prefs.setAlias("weather", "media", true)
        x.action("media")
    """)
    observations["duplicateAlias"] = evaluate("""
        x.prefs.setAlias("controls", "zz", true)
        x.prefs.setAlias("weather", "zz", true)
        x.action("zz")
    """)
    observations["aliasValidation"] = evaluate("""
        const accepted = x.prefs.setAlias("controls", "Café", true)
        const conflict = x.prefs.setAlias("weather", "CAFE", true)
        const reserved = x.prefs.setAlias("weather", "esquemas soft", true)
        const cleared = x.prefs.setAlias("controls", "", true)
        const reused = x.prefs.setAlias("weather", "cafe", true)
        ;[accepted, conflict, reserved, cleared, reused, x.action("café")[0]]
    """)
    observations["storedAliases"] = evaluate("""
        x.prefs.overrides = {actionAliases:{weather:"media", controls:"go", settings:"GO", random:7},
                             appAliases:{a:42, b:"demo"}}
        ;[x.prefs.actionAliases, x.prefs.appAliases]
    """)
    observations["clipboardRoutes"] = evaluate("""
        x.prefs.setPreference("clipboardHistory", true)
        x.prefs.setPrefix("clipboard", "clip")
        ;({original:x.prefs.launcherTool("cb test"), custom:x.prefs.launcherTool("clip test")})
    """)
    observations["previewAfterEviction"] = evaluate("""
        x.wall.previews = {abc123: "file:///missing.jpg"}
        x.store.managed = false
        x.wall.preview({id: "abc123"})
        ;({retrying:x.wall.previewJob.running, error:x.wall.previewError, url:x.wall.previews.abc123})
    """)
    observations["thumbnailAfterEviction"] = evaluate("""
        x.wall.thumbnails = {abc123: "file:///missing.jpg"}
        x.wall.results = [{id:"abc123"}]
        x.wall.queueThumbnails()
        ;[x.wall.thumbnailJob.running, x.wall.thumbnailId, x.wall.thumbnails.abc123 === undefined]
    """)
    observations["staleUpdateAfterReload"] = evaluate("""
        x.store.data = JSON.stringify({state:"running", time:Date.now(),
            message:"working", root:x.updates.configPath()})
        x.updates.readUpdateResult()
        const wasApplying = x.updates.applying
        x.store.data = "{"
        x.updates.readUpdateResult()
        const survived = x.updates.applying
        x.updates.result.time = Date.now() - 400000
        x.store.data = ""
        x.updates.readUpdateResult()
        ;({wasApplying, survived, applying:x.updates.applying, failed:x.updates.updateFailed,
           startedAt:x.updates.startedAt})
    """)
    observations["updateCompletion"] = evaluate("""
        ["success", "failed"].map(state => {
            x.updates.startedAt = Date.now() - 20000
            x.updates.result = null
            const report = {root:x.updates.configPath(), message:"working",
                            state:"running", time:Date.now() - 10000}
            x.store.data = JSON.stringify(report)
            x.updates.readUpdateResult()
            x.store.data = JSON.stringify(Object.assign({}, report, {root:"other"}))
            x.updates.readUpdateResult()
            const survived = x.updates.applying
            x.store.data = JSON.stringify(Object.assign({}, report, {state:state, time:Date.now()}))
            x.updates.readUpdateResult()
            return [survived, x.updates.applying, x.updates.result.state]
        })
    """)
    observations["nextNoticeWithoutNewHoverEvent"] = evaluate("""
        x.notices.post("one", "", "x", {})
        x.notices.post("two", "", "x", {})
        x.notices.paused = true
        const wasPaused = !x.notices.expiry.running
        x.notices.dismiss()
        ;({wasPaused, title:x.notices.current.title, paused:x.notices.paused,
           running:x.notices.expiry.running})
    """)
    observations["noticeResume"] = evaluate("""
        x.notices.paused = false
        const resumed = x.notices.expiry.running
        x.notices.paused = true
        x.notices.dismiss()
        const cleared = !x.notices.paused && !x.notices.current && !x.notices.expiry.running
        x.notices.post("three", "", "x", {})
        ;[resumed, cleared, x.notices.expiry.running]
    """)
    observations["silenceApplications"] = evaluate("""
        const queue = x.notices
        queue.clear()
        queue.post("app", "", "", {origin:"windows"})
        queue.post("local", "", "")
        queue.post("another", "", "", {origin:"windows"})
        queue.silenceApplications()
        ;[queue.current.title, queue.pending.length, queue.expiry.running]
    """)
    for label, content in (
        ("project", (YASB.parent / "glazewm/config.yaml").read_text(encoding="utf-8-sig")),
        ("unindented", "workspaces:\n- name: '1'\n- name: '2'\n"),
        ("reordered", "workspaces:\n  - display_name: Main\n    name: '1'\n"),
        ("nested", "\ufeffworkspaces: # catalog\n  - display_name: One\n    name: 'a #1' # note\n"
                   "    extra:\n      - name: ignored\n  -\n    name: 'O''Brien'\n"
                   "  - name: \"Café\"\nbinding_modes:\n  - name: resize\n"),
    ):
        expected = [str(item["name"]) for item in yaml.safe_load(content)["workspaces"]]
        engine.globalObject().setProperty("content", engine.evaluate(json.dumps(content)))
        actual = evaluate("x.store.managed=true; x.store.data=content; x.catalog.refreshConfig(); x.catalog.configuredNames")
        observations[label] = dict(expected=expected, actual=actual)
    observations["sharedWorkspaces"] = evaluate("""
        const previousNames = x.catalog.configuredNames
        x.secondFrame.catalog.refreshConfig()
        const shared = x.catalog === x.secondFrame.catalog
        const unchanged = previousNames === x.catalog.configuredNames
        x.store.data = "workspaces:\\n  - name: 'new'"
        x.secondFrame.catalog.refreshConfig()
        ;[shared, unchanged, x.catalog.configuredNames]
    """)
    observations["reconnect"] = evaluate("""
        const ws = x.catalog
        ws.configuredNames = ["1", "2"]
        ws.connection.workspaces = [{name:"3", focused:true}]
        ws.step(1)
        const offline = ws.workspaces.map(item => item.name)
        const blocked = !ws.focusCommand.running
        ws.connection.connected = true
        ws.step(1)
        const dormant = ws.focusCommand.command.slice(-1)[0]
        ws.focusCommand.complete("")
        ws.connection.workspaces = [{name:"1"}, {name:"2"}]
        ws.step(1)
        const forward = ws.connection.activated
        ws.step(-1)
        ;[offline, blocked, dormant, forward, ws.connection.activated]
    """)
    observations["missingWorkspaceSnapshot"] = evaluate("""
        x.catalog.connection.workspaces = undefined
        x.catalog.step(1)
        ;[x.catalog.workspaces.map(row => row.name), x.catalog.focusCommand.running]
    """)
    obj.deleteLater()
    QTest.qWait(5)
    return observations


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        print(json.dumps(inspect(folder), indent=2))
