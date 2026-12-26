"""Desktop regression tests for updates."""

import unittest

from desktop_support import (
    json,
    tempfile,
    Path,
    QObject,
    Property,
    QUrl,
    Signal,
    QJSEngine,
    QQmlComponent,
    YASB,
    settings_engine,
    copy_service,
)


class UpdateTests(unittest.TestCase):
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
const stable = newestRelease(recent, false)
const beta = newestRelease(recent, true)
const releaseOrder = {
    stable: stable.tag,
    beta: beta.tag,
    promotion: compareVersions(parseVersion("1.0.0"), beta.version),
    invalid: parseVersion("1.0.0" + String.fromCharCode(10)) === null
}
releaseOrder
""")
        self.assertFalse(result.isError(), result.toString())
        self.assertEqual(result.toVariant(), {
            "stable": "v0.10.0",
            "beta": "v1.0.0-beta.10",
            "promotion": 1,
            "invalid": True,
        })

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
