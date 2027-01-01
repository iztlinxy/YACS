"""Exercise the real lyrics panel without a local library or network requests."""

import json
import tempfile
import unittest

from desktop_support import Path, QObject, QQmlComponent, QTest, QUrl, YASB, settings_engine


class MediaTests(unittest.TestCase):
    def test_change_track_during_lookup(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("Process 1.0 Process.qml\nsingleton Environment 1.0 Environment.qml\n")
            (module / "Environment.qml").write_text(
                'pragma Singleton\nimport QtQml\nQtObject { function value(name) { return "" } }')
            (module / "Process.qml").write_text("""import QtQml
QtObject {
    objectName: "lookup"
    property var command
    property string format
    property string encoding
    property int timeout
    property string output
    property bool running: false
    signal finished(int code)
    signal failed(string message)
    function run() { running = true }
    function kill() { running = false }
    function complete(text) { output = text; running = false; finished(0) }
}
""")
            component = QQmlComponent(engine)
            component.setData(f'''
import QtQuick
import Yasb
import "{(YASB / 'modules/dashboard').as_uri()}" as Dashboard
Dashboard.DashboardLyrics {{
    artist: "Example"; title: ""; seconds: 1; duration: 60
    Component.onCompleted: {{ FileStore.managed = false; title = "First" }}
}}
'''.encode(), QUrl())
            lyrics = component.create()
            self.assertIsNotNone(lyrics, component.errorString())
            job = lyrics.findChild(QObject, "lookup")
            QTest.qWait(550)
            self.assertTrue(job.property("running"))
            lyrics.setProperty("title", "Second")
            self.assertFalse(job.property("running"))
            job.complete("invalid stale response")
            self.assertFalse(lyrics.property("failed"))
            QTest.qWait(550)
            self.assertIn("track_name=Second", job.property("command").toVariant()[-1])
            match = {"trackName": "Second", "artistName": "Example", "duration": 60}
            job.complete(json.dumps([dict(match, syncedLyrics={"invalid": True}),
                                     dict(match, plainLyrics="Current track")]))
            self.assertEqual(lyrics.property("lines").toVariant(), [{"text": "Current track"}])
            lyrics.setProperty("visible", False)
            self.assertEqual(lyrics.property("lines").toVariant(), [])
            lyrics.deleteLater()
