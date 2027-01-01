"""Desktop regression tests for updates."""

import unittest

from desktop_support import (
    json,
    shutil,
    tempfile,
    Path,
    QObject,
    Property,
    QUrl,
    Signal,
    QJSEngine,
    QQmlComponent,
    QTest,
    YASB,
    settings_engine,
    copy_service,
)


class UpdateTests(unittest.TestCase):
    def test_timeline_keeps_installed_release_without_mutating_history(self):
        engine = QJSEngine()
        script = (YASB / "services/updates/YacsRelease.js").read_text(encoding="utf-8")
        result = engine.evaluate(script + """
const releases = releaseHistory([1, 2, 3, 4, 5, 6, 7].map(n => ({ tag_name: "v1." + n + ".0" })), false)
const older = timeline(releases, "1.1.0")
const local = timeline(releases, "1.6.1")
const checks = {
    older: older.map(row => row.tag),
    published: older[5] === releases[6],
    local: local[1].localOnly && local[1].tag,
    latest: timeline(releases, "2.0.0")[0].tag,
    empty: timeline([], "1.0.0").length,
    invalid: timeline(releases, "bad")[5].tag,
    original: releases.length
}
checks
""")
        self.assertFalse(result.isError(), result.toString())
        self.assertEqual(result.toVariant(), {
            "older": ["v1.7.0", "v1.6.0", "v1.5.0", "v1.4.0", "v1.3.0", "v1.1.0"],
            "published": True, "local": "v1.6.1", "latest": "v2.0.0",
            "empty": 0, "invalid": "v1.2.0", "original": 7,
        })

    def test_yacs_release_order(self):
        engine = QJSEngine()
        script = (YASB / "services/updates/YacsRelease.js").read_text(encoding="utf-8")
        result = engine.evaluate(script + """
const recent = [
    { tag_name: "v0.9.0" },
    { tag_name: "v1.0.0-beta.10", prerelease: true },
    { tag_name: "v1.0.0-beta.2", prerelease: true },
    { tag_name: "v3.0.0", draft: true },
    { tag_name: "v2.0.0-rc.1", prerelease: true },
    { tag_name: "v2.00.0" },
    { tag_name: "v0.10.0" }
]
const stable = releaseHistory(recent, false)[0]
const beta = releaseHistory(recent, true)[0]
const releaseOrder = {
    stable: stable.tag,
    beta: beta.tag,
    promotion: compareVersions(parseVersion("1.0.0"), beta.version),
    invalid: parseVersion("1.0.0" + String.fromCharCode(10)) === null,
    history: releaseHistory(recent.concat(recent), false).map(release => release.tag)
}
releaseOrder
""")
        self.assertFalse(result.isError(), result.toString())
        self.assertEqual(result.toVariant(), {
            "stable": "v0.10.0",
            "beta": "v1.0.0-beta.10",
            "promotion": 1,
            "invalid": True,
            "history": ["v0.10.0", "v0.9.0"],
        })

    def test_updates_page(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Window {{
    width: 632; height: 720; visible: true
    color: Caelestia.lowest
    property alias monitor: updateMonitor
    property string summary: page.summary
    property string saved: Desktop.overrides.updateChannel || ""
    property bool showIndicator: Desktop.enabled("updateIndicator")
    QtObject {{
        id: updateMonitor
        property string installedVersion: "2.3.2"
        property string latestVersion: "2.3.2"
        property bool checking: false
        property bool applying: false
        property bool updateAvailable: false
        property bool packageInstall: true
        property string error: ""
        property string updateMessage: ""
        property bool updateFailed: false
        property date checked
        property string downloadUrl: ""
        property string releasesUrl: "https://github.com/iztlinxy/YACS/releases"
        property string releaseUrl: releasesUrl
        readonly property bool includeBeta: Desktop.updateChannel === "beta"
        property int checks: 0
        property int applies: 0
        property var history: ["2.3.2", "2.3.1", "2.3.0", "2.2.4", "2.2.3", "2.2.2"]
            .map(version => ({{tag: "v" + version, version: {{value: version}}}}))
        function check() {{ checks++ }}
        function applyUpdate() {{ applies++ }}
        function setChannel(value) {{ Desktop.setUpdateChannel(value) }}
        function configPath() {{ return "C:/YACS" }}
    }}
    Settings.UpdatesPage {{
        id: page
        x: 16; y: 16; width: parent.width - 32
        monitor: updateMonitor
    }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            QTest.qWait(40)
            self.assertEqual(window.property("summary"), "You're up to date")
            timeline = window.findChild(QObject, "versionTimeline")
            entries = [item for item in timeline.childItems() if item.objectName().startswith("release_")]
            self.assertEqual(len(entries), 6)
            self.assertTrue(entries[0].property("installed"))
            monitor = window.property("monitor")
            check = window.findChild(QObject, "checkForUpdates")
            check.clicked.emit()
            self.assertEqual(monitor.property("checks"), 1)
            monitor.setProperty("checking", True)
            self.assertFalse(check.property("enabled"))
            self.assertEqual(window.property("summary"), "Checking for updates…")
            self.assertFalse(window.findChild(QObject, "updateChannelChoice").property("enabled"))
            monitor.setProperty("checking", False)
            window.findChild(QObject, "updateChannelChoice").activated.emit(1)
            self.assertTrue(monitor.property("includeBeta"))
            self.assertEqual(window.property("saved"), "beta")
            window.findChild(QObject, "updateIndicator").clicked.emit()
            self.assertFalse(window.property("showIndicator"))
            details = window.findChild(QObject, "installationDetails")
            self.assertFalse(details.property("visible"))
            window.findChild(QObject, "customizeInstallation").setProperty("checked", True)
            self.assertTrue(details.property("visible"))
            apply = window.findChild(QObject, "applyUpdate")
            self.assertFalse(apply.property("visible"))
            monitor.setProperty("downloadUrl", "https://example.com/YACS.zip")
            monitor.setProperty("updateAvailable", True)
            monitor.setProperty("latestVersion", "2.4.0")
            self.assertTrue(apply.property("visible"))
            apply.clicked.emit()
            self.assertEqual(monitor.property("applies"), 1)
            monitor.setProperty("applying", True)
            self.assertFalse(apply.property("enabled"))
            self.assertEqual(window.property("summary"), "Updating YACS…")
            monitor.setProperty("applying", False)
            monitor.setProperty("packageInstall", False)
            self.assertFalse(apply.property("visible"))
            monitor.setProperty("error", "Could not reach GitHub")
            self.assertEqual(window.property("summary"), "Could not check for updates")
            for width in (360, 632, 900):
                window.setWidth(width)
                QTest.qWait(30)
                choice = window.findChild(QObject, "updateChannelChoice")
                point = choice.mapToScene(choice.position() * 0)
                self.assertGreaterEqual(point.x(), 0)
                self.assertLessEqual(point.x() + choice.width(), width)
            window.close()
            window.deleteLater()

    def test_yacs_updates_native_response(self):
        payload = {"releases": [{
            "tag_name": "v0.2.0",
            "assets": [
                {"name": "YACS-v0.2.0.zip", "state": "uploaded"},
                {"name": "YACS-v0.2.0.zip.sha256", "state": "uploaded"},
            ],
        }]}

        class Response(QObject):
            changed = Signal()
            data = Property("QVariant", lambda self: payload, notify=changed)
            output = Property(str, lambda self: json.dumps(payload), notify=changed)

        response = Response()
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder)
            engine.rootContext().setContextProperty("releaseResponse", response)
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("Process 1.0 Process.qml\n")
            (module / "Process.qml").write_text("""import QtQml
QtObject {
    property var command
    property string format
    property int timeout
    property bool running: false
    property var data: releaseResponse.data
    property bool launching: false
    property string output: launching ? '{"error":"Expected launch diagnostic"}' : releaseResponse.output
    signal finished(int code)
    signal failed(string message)
    function run() { launching = command[0].endsWith("UpdaterHost.exe"); finished(0) }
}
""")
            copy_service(folder, "YacsUpdates")
            shutil.copytree(YASB / "settings", Path(folder) / "settings")
            probe = QQmlComponent(engine)
            probe.setData(b"""
import QtQml
import Yasb
import "services" as Services
QtObject {
    property var monitor: Services.YacsUpdates
    function check(managed) {
        FileStore.managed = managed
        FileStore.data = '{"name":"YACS","version":"0.1.0"}'
        monitor.check()
    }
}
""", QUrl.fromLocalFile(str(Path(folder) / "UpdatesProbe.qml")))
            self.assertTrue(probe.isReady(), probe.errorString())
            obj = probe.create()
            self.assertIsNotNone(obj, probe.errorString())
            monitor = obj.property("monitor")
            for packaged in (True, False):
                with self.subTest(packaged=packaged):
                    obj.check(packaged)
                    self.assertEqual(monitor.property("error"), "")
                    self.assertEqual(monitor.property("latestVersion"), "0.2.0")
                    self.assertEqual(monitor.property("packageInstall"), packaged)
                    self.assertTrue(monitor.property("downloadUrl").endswith("/YACS-v0.2.0.zip"))
                    self.assertTrue(monitor.property("checked").isValid())
                    if packaged:
                        monitor.applyUpdate()
                        self.assertTrue(monitor.property("updateFailed"))
                        self.assertEqual(monitor.property("updateMessage"), "Expected launch diagnostic")
                        self.assertEqual(monitor.property("startedAt"), 0)
                        engine.globalObject().setProperty("updates", engine.newQObject(monitor))
                        self.assertTrue(engine.evaluate('updates.updater.command[0].endsWith("UpdaterHost.exe")').toBool())
                        engine.evaluate('updates.updater.failed("Access denied")')
                        self.assertIn("Access denied", monitor.property("updateMessage"))
            payload["releases"].append({"tag_name": "v0.3.0-beta.1", "prerelease": True})
            response.changed.emit()
            obj.check(True)
            self.assertEqual(monitor.property("latestVersion"), "0.2.0")
            monitor.setChannel("beta")
            self.assertEqual(monitor.property("latestVersion"), "0.3.0-beta.1")
            monitor.setChannel("invalid")
            self.assertEqual(monitor.property("latestVersion"), "0.3.0-beta.1")
            monitor.setChannel("stable")
            self.assertEqual(monitor.property("latestVersion"), "0.2.0")
            payload["releases"][0]["assets"].pop()
            response.changed.emit()
            obj.check(True)
            self.assertEqual(monitor.property("downloadUrl"), "")

            for payload, error in [
                ({"releases": []}, ""),
                ({"error": "GitHub rate limit reached."}, "GitHub rate limit reached."),
                ({"releases": {}}, "The Windows release check returned an unreadable response."),
            ]:
                with self.subTest(payload=payload):
                    response.changed.emit()
                    obj.check(True)
                    self.assertEqual(monitor.property("error"), error)
                    self.assertEqual(monitor.property("downloadUrl"), "")


if __name__ == "__main__":
    unittest.main()
