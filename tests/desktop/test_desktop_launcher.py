"""Desktop regression tests for launcher."""

import json
import tempfile
import unittest

from desktop_support import (
    QJSEngine, QQmlComponent, QUrl, Path, launcher_engine, Qt, QTest,
    YASB,
)


class LauncherTests(unittest.TestCase):
    def test_provider_keyboard(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            component = QQmlComponent(engine)
            component.setData(f'''
import QtQuick
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Window {{
    width: 400; height: 90; visible: true
    property int executed: -1
    property bool onlyHeaders: false
    Launcher.ProviderResults {{
        id: list
        anchors.fill: parent
        model: 50
        delegate: Item {{
            required property int index
            height: 40; width: 300
            enabled: !onlyHeaders && index > 0 && index < 49 && index !== 2
        }}
        onChosen: index => executed = index
    }}
    TextInput {{
        focus: true
        Keys.onPressed: event => event.accepted = list.handleKey(event.key)
    }}
}}
'''.encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            QTest.qWait(30)
            QTest.keyClick(window, Qt.Key_Return)
            self.assertEqual(window.property("executed"), -1)
            for key, index in [(Qt.Key_Down, 1), (Qt.Key_Down, 3), (Qt.Key_Up, 1),
                               (Qt.Key_Up, 48), (Qt.Key_Down, 1)]:
                QTest.keyClick(window, key)
                QTest.keyClick(window, Qt.Key_Return)
                self.assertEqual(window.property("executed"), index)
            window.setProperty("onlyHeaders", True)
            window.setProperty("executed", -1)
            QTest.keyClick(window, Qt.Key_Down)
            QTest.keyClick(window, Qt.Key_Enter)
            self.assertEqual(window.property("executed"), -1)
            window.close()

    def test_reused_catalog_and_rebuild(self):
        engine = QJSEngine()
        result = engine.evaluate((YASB / "modules/launcher/Apps.js").read_text() + """
const apps = [{id:"a", name:"Alpha"}, {id:"b", name:"Alpha"}, {id:"c", name:"Alpha Pro"},
              {id:"d", name:"Alpine"}, {id:"e", name:"Hidden"}]
const first = catalog(apps, ["d", "missing", "d"], ["e"], {d:"demo"}, {c:4, b:2})
const ids = (index, query, limit=10) => results(index, query, true, limit).map(a => a.id)
const queries = [ids(first, ""), ids(first, "alpha", 2), ids(first, "al"),
                 ids(first, "demo"), ids(first, "ap"), ids(first, "hidden"), ids(first, "")]
const next = catalog(apps, [], ["b"], {a:"demo"}, {})
queries.push(ids(next, "demo"), ids(next, "alpha"), ids(next, "hidden"),
             apps.every(app => !app.group && app.rank === undefined))
queries
""")
        self.assertFalse(result.isError(), result.toString())
        self.assertEqual(result.toVariant(), [
            ["d", "c", "b", "a"], ["b", "a"], ["c", "b", "a", "d"],
            ["d"], ["c"], [], ["d", "c", "b", "a"], ["a"], ["a", "c"], ["e"], True,
        ])

    def test_search_ranking(self):
        engine = QJSEngine()
        script = (YASB / "modules/launcher/Apps.js").read_text()
        build = engine.evaluate(script + "\ncatalog")
        results = engine.evaluate("results")
        apps = [{"id": str(i), "name": n} for i, n in enumerate(
            ["Visual Studio Code", "CÃ¡mara", "Firefox", "Calculator"])]
        def names(term, hidden=None, fuzzy=True, limit=40):
            args = [apps, ["0"], hidden or [], {"2": "browser"}, {"3": 8}]
            index = build.call([engine.evaluate("(" + json.dumps(arg) + ")") for arg in args])
            self.assertFalse(index.isError(), index.toString())
            data = results.call([index, engine.toScriptValue(term), engine.toScriptValue(fuzzy), engine.toScriptValue(limit)])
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
            for prefix, tool in [("@", "windows"), ("=", "calculator"), ("~", "units")]:
                self.assertEqual(obj.tool(prefix + " test"), tool)
            for key, prefix, tool in [("launcherFiles", "/", "files"), ("clipboardHistory", "cb", "clipboard")]:
                obj.toggle(key)
                self.assertEqual(obj.tool(prefix + " test"), tool)
                obj.toggle(key)
                self.assertEqual(obj.tool(prefix + " test"), "")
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
