"""Desktop regression tests for launcher."""

import json
import tempfile
import unittest

from desktop_support import (
    QJSEngine, QQmlComponent, QUrl, Path, launcher_engine,
    YASB,
)


class LauncherTests(unittest.TestCase):
    def test_search_ranking(self):
        engine = QJSEngine()
        results = engine.evaluate((YASB / "modules/launcher/Apps.js").read_text() + "\nresults")
        apps = [{"id": str(i), "name": n} for i, n in enumerate(
            ["Visual Studio Code", "CÃ¡mara", "Firefox", "Calculator"])]
        def names(term, hidden=None, fuzzy=True, limit=40):
            args = [apps, ["0"], hidden or [], {"2": "browser"}, {"3": 8}, term, fuzzy, limit]
            data = results.call([engine.evaluate("(" + json.dumps(arg) + ")") for arg in args])
            self.assertFalse(data.isError(), data.toString())
            return [entry["name"] for entry in data.toVariant()]

        self.assertEqual(names("")[:2], ["Visual Studio Code", "Calculator"])
        self.assertEqual(names("vsc"), ["Visual Studio Code"])
        self.assertEqual(names("camara"), ["CÃ¡mara"])
        self.assertEqual(names("fireofx"), ["Firefox"])
        self.assertEqual(names("fireofx", fuzzy=False), [])
        self.assertEqual(names("browser"), ["Firefox"])
        self.assertEqual(names("browser", ["2"]), [])
        self.assertNotIn("Visual Studio Code", names("", ["0"]))
        self.assertEqual(len(names("ca", limit=1)), 1)

    def test_launcher_preferences(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("LaunchpadApps 1.0 LaunchpadApps.qml\n")
                file.write("QuickLaunchSearch 1.0 QuickLaunchSearch.qml\n")
            (module / "QuickLaunchSearch.qml").write_text("""import QtQml
QtObject {
    property var providers
    property int maxResults
}""")
            (module / "LaunchpadApps.qml").write_text("""import QtQml
QtObject {
    property bool loading: false
    property var apps: [{name: "Example", id: "abc"}]
}""")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/settings').as_uri()}" as Settings
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Item {{
    width: 480; height: 2000
    Settings.LauncherPage {{ id: page; width: parent.width }}
    Settings.ServicesPage {{ id: services; width: parent.width }}
    Launcher.AppSearch {{ id: search }}
    property string config: JSON.stringify(search.providers)
    function toggle(key) {{ Desktop.toggle(key) }}
    function record() {{ Desktop.recordLaunch("abc") }}
    property string saved: FileStore.data
    function tool(text) {{ return Desktop.launcherTool(text) }}
    function clipboardHint() {{ return find("clipboardHint", services).text }}
    function find(name, item = page) {{
        if (item.objectName === name) return item
        for (const child of item.children || []) {{
            const found = find(name, child)
            if (found) return found
        }}
        return null
    }}
}}
""".encode(), QUrl())
            obj = component.create()
            self.assertIsNotNone(obj, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(obj))
            for query, expected in [(":cat", "emoji"), ("#fff", ""), ("?test", ""),
                                    ("/test", ""), ("cb", ""), (">", "actions")]:
                self.assertEqual(obj.tool(query), expected)
            config = json.loads(obj.property("config"))
            self.assertTrue(config["emoji"]["enabled"])
            for provider in ("color", "file_search", "web_search", "clipboard_history", "system_commands"):
                self.assertFalse(config[provider]["enabled"])
            obj.toggle("launcherWeb")
            self.assertEqual(obj.tool("?news"), "web")
            self.assertTrue(json.loads(obj.property("config"))["web_search"]["enabled"])
            obj.record()
            self.assertNotIn("launchCounts", json.loads(obj.property("saved")))
            obj.toggle("launcherFrequent")
            obj.record()
            self.assertEqual(json.loads(obj.property("saved"))["launchCounts"], {"abc": 1})
            def control(name):
                return engine.evaluate(f'probe.find("{name}")').toQObject()
            clipboard = control("prefix_clipboard")
            for value in ("clip", "!", "cb"):
                clipboard.setProperty("text", value)
                clipboard.editingFinished.emit()
                self.assertIn(f"Type {value} followed", obj.clipboardHint())
            action = control("actionAlias_weather")
            for value, expected in (("forecast", "forecast"), ("media", "forecast"), ("", "")):
                action.setProperty("text", value)
                action.editingFinished.emit()
                self.assertEqual(action.property("text"), expected)
            prefix = control("prefix_actions")
            prefix.setProperty("text", "@")
            prefix.editingFinished.emit()
            self.assertEqual(obj.tool(">"), "actions")
            prefix.setProperty("text", "go")
            prefix.editingFinished.emit()
            self.assertEqual(obj.tool("go weather"), "actions")
            self.assertEqual(obj.tool("google"), "")
            self.assertEqual(obj.tool(">"), "")
            emoji = control("prefix_emoji")
            emoji.setProperty("text", "emo")
            emoji.editingFinished.emit()
            self.assertEqual(obj.tool("emo cat"), "emoji")
            self.assertEqual(json.loads(obj.property("config"))["emoji"]["prefix"], "emo")
            alias = control("alias_abc")
            alias.setProperty("text", "demo")
            alias.editingFinished.emit()
            control("hide_abc").clicked.emit()
            saved = json.loads(obj.property("saved"))
            self.assertEqual(saved["appAliases"]["abc"], "demo")
            self.assertEqual(saved["hiddenApps"], ["abc"])
            control("hide_abc").clicked.emit()
            self.assertEqual(json.loads(obj.property("saved"))["hiddenApps"], [])
            obj.deleteLater()

    def test_launcher(self):
        engine = QJSEngine()
        script = (YASB / "modules/launcher/Actions.js").read_text(encoding="utf-8")
        result = engine.evaluate(script + "\nmatching")
        self.assertTrue(result.isCallable(), result.toString())
        for term, first in [
            ("musica", "media"), (" FONDOS ", "wallpapers"), ("weather", "weather"),
            ("CALCULADORA", "calculator"), ("ventanas", "windows"),
            ("Music", "media"), ("Random wallpaper", "random"), ("Unit converter", "units"),
        ]:
            self.assertEqual(result.call([term]).toVariant()[0]["id"], first)
        self.assertEqual(result.call(["shutdown"]).toVariant(), [])
        actions = result.call([""]).toVariant()
        self.assertEqual({a["page"] for a in actions if "page" in a}, set(range(4)))
        self.assertFalse(any("tool" in action for action in actions))
        self.assertEqual(result.call(["radio", engine.evaluate('({media: "radio"})')]).toVariant()[0]["id"], "media")
        self.assertEqual(len(actions), len({a["id"] for a in actions}))


if __name__ == "__main__":
    unittest.main()
