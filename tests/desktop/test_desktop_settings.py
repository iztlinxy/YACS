"""Desktop regression tests for settings."""

import unittest

from desktop_support import (
    json,
    subprocess,
    tempfile,
    Path,
    PySide6,
    QObject,
    QPoint,
    Property,
    Qt,
    QUrl,
    QQmlComponent,
    QTest,
    YASB,
    YASB_INSTALL_DIR,
    APP,
    settings_engine,
    launcher_engine,
)


class SettingsTests(unittest.TestCase):
    def test_regional_preferences(self):
        saved = json.dumps({"localeName": "es_MX", "weatherUnits": "imperial", "volume": False})
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, saved)
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQml
import "{(YASB / 'settings').as_uri()}"
import Yasb
QtObject {{
    property string locale: Desktop.localeName
    property string units: Desktop.weatherUnits
    property string saved: FileStore.data
    function change() {{
        Desktop.setRegionLocale("en_GB")
        Desktop.setWeatherUnits("metric")
    }}
    function invalid() {{
        Desktop.setRegionLocale("invalid")
        Desktop.setWeatherUnits("invalid")
    }}
}}
""".encode(), QUrl())
            page = component.create()
            self.assertIsNotNone(page, component.errorString())
            self.assertEqual(page.property("locale"), "es_MX")
            self.assertEqual(page.property("units"), "imperial")
            engine.globalObject().setProperty("page", engine.newQObject(page))
            engine.evaluate("page.change()")
            self.assertEqual(page.property("locale"), "en_GB")
            self.assertEqual(page.property("units"), "metric")
            values = json.loads(page.property("saved"))
            self.assertEqual(values["localeName"], "en_GB")
            self.assertEqual(values["weatherUnits"], "metric")
            self.assertFalse(values["volume"])
            engine.evaluate("page.invalid()")
            self.assertEqual(json.loads(page.property("saved")), values)
            page.deleteLater()

    def test_panel_settings(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb
import Yasb.Bar
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/settings').as_uri()}" as Settings
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Item {{
    width: 600
    height: 1600
    Settings.PanelsPage {{ id: panels; width: parent.width }}
    Launcher.LauncherResult {{
        id: result
        objectName: "result"
        y: panels.height
        width: 300
        title: "Example app"
        description: "Open app"
        bar: BarBase {{
            theme: ({{ colors: {{ text: "white", textSecondary: "gray", selected: "black", hover: "black" }} }})
        }}
    }}
    property string saved: FileStore.data
    function restore() {{ Desktop.save({{}}) }}
    function descriptionVisible() {{ return result.contentItem.children[1].children[1].visible }}
    function find(name, item = panels) {{
        if (item.objectName === name) return item
        for (const child of item.children || []) {{
            const match = find(name, child)
            if (match) return match
        }}
        return null
    }}
}}
""".encode(), QUrl())
            page = component.create()
            self.assertIsNotNone(page, component.errorString())
            page.restore()
            engine.globalObject().setProperty("page", engine.newQObject(page))
            expected = {
                "dashboard": ["dashboardHover", "visualizer"],
                "launcher": ["launcherSearchTop", "launcherIcons", "launcherDescriptions", "launcherPinning"],
                "sidebar": ["clock24", "keyboard", "volume", "microphone",
                            "network", "bluetooth", "logitechMouse", "battery", "powerPlans"],
                "desktop": ["desktopClock", "desktopVisualizer"],
                "indicators": ["osd", "micOsd", "eventBanners"],
            }
            for panel, keys in expected.items():
                with self.subTest(panel=panel):
                    header = engine.evaluate(f'page.find("{panel}Panel")').toQObject()
                    self.assertIsNotNone(header)
                    self.assertFalse(header.property("checked"))
                    header.setProperty("checked", True)
                    for key in keys:
                        row = engine.evaluate(f'page.find("{key}")').toQObject()
                        self.assertIsNotNone(row, key)
                        self.assertTrue(row.property("visible"), key)
                        selected = row.property("selected")
                        row.clicked.emit()
                        self.assertEqual(row.property("selected"), not selected, key)
                        self.assertEqual(json.loads(page.property("saved"))[key], not selected)
                    header.setProperty("checked", False)
                    for key in keys:
                        self.assertFalse(engine.evaluate(f'page.find("{key}").visible').toBool(), key)

            result = page.findChild(QObject, "result")
            self.assertFalse(result.property("showIcon"))
            description = engine.evaluate("page.descriptionVisible()")
            self.assertFalse(description.isError(), description.toString())
            self.assertFalse(description.toBool())
            page.restore()
            self.assertTrue(result.property("showIcon"))
            self.assertTrue(engine.evaluate("page.descriptionVisible()").toBool())
            self.assertFalse(engine.evaluate('page.find("launcherSearchTop").selected').toBool())
            page.deleteLater()

    def test_pinned_apps(self):
        saved = json.dumps({"volume": False, "launcherPinnedApps": ["beta", "missing", "beta", None, ""]})
        for session in range(2):
            with self.subTest(session=session), tempfile.TemporaryDirectory() as folder:
                engine = settings_engine(folder, saved)
                component = QQmlComponent(engine)
                component.setData(f"""
import QtQml
import Yasb
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/launcher/Apps.js').as_uri()}" as Apps
QtObject {{
    property var apps: [{{ id: "alpha", name: "Alpha" }}, {{ id: "beta", name: "Beta" }},
        {{ id: "other", name: "Alpha" }}, {{ id: "gamma", name: "Gamma" }}]
    property string ordered: JSON.stringify(Apps.ordered(apps, Desktop.activePinnedApps))
    property string saved: FileStore.data
    property bool volume: Desktop.enabled("volume")
    function toggle(id) {{ Desktop.togglePinnedApp(id) }}
    function togglePinning() {{ Desktop.toggle("launcherPinning") }}
    function match(title, path) {{ return Apps.idForResult(apps, title, path) }}
}}
""".encode(), QUrl())
                obj = component.create()
                self.assertIsNotNone(obj, component.errorString())
                self.assertFalse(obj.property("volume"))
                self.assertEqual([app["id"] for app in json.loads(obj.property("ordered"))],
                                 ["beta", "alpha", "other", "gamma"] if session == 0
                                 else ["gamma", "alpha", "other", "beta"])
                self.assertEqual(obj.match("Alpha", ""), "")
                self.assertEqual(obj.match("Alpha", "other"), "other")
                self.assertEqual(obj.match("Beta", ""), "beta")
                self.assertEqual(obj.match("Calculator", ""), "")
                if session == 0:
                    obj.toggle("gamma")
                    self.assertEqual([app["id"] for app in json.loads(obj.property("ordered"))],
                                     ["beta", "gamma", "alpha", "other"])
                    obj.toggle("beta")
                    saved = obj.property("saved")
                    self.assertEqual(json.loads(saved)["launcherPinnedApps"], ["missing", "gamma"])
                    obj.toggle("   ")
                    self.assertEqual(obj.property("saved"), saved)
                self.assertEqual([app["group"] for app in json.loads(obj.property("ordered"))],
                                 ["Pinned", "All apps", "All apps", "All apps"])
                previous_pins = json.loads(obj.property("saved"))["launcherPinnedApps"]
                obj.togglePinning()
                self.assertEqual([app["name"] for app in json.loads(obj.property("ordered"))],
                                 ["Alpha", "Alpha", "Beta", "Gamma"])
                self.assertTrue(all(app["group"] == "All apps" for app in json.loads(obj.property("ordered"))))
                disabled = obj.property("saved")
                self.assertFalse(json.loads(disabled)["launcherPinning"])
                obj.toggle("alpha")
                self.assertEqual(obj.property("saved"), disabled)
                obj.togglePinning()
                self.assertEqual(json.loads(obj.property("saved"))["launcherPinnedApps"], previous_pins)
                self.assertEqual(json.loads(obj.property("ordered"))[0]["group"], "Pinned")
                obj.deleteLater()

    def test_app_pin_button(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb.Bar
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Window {{
    width: 360; height: 200; visible: true
    property int launches: 0
    property bool pinned: row.pinned
    property string pins: JSON.stringify(Desktop.pinnedApps)
    BarBase {{
        id: bar
        theme: ({{ colors: {{ text: "white", textSecondary: "gray", card: "black", selected: "black", hover: "black" }} }})
    }}
    Launcher.LauncherResult {{
        id: row
        width: 300
        bar: bar
        appId: "example"
        title: "Example"
        description: "Open app"
        onClicked: launches++
        onPinToggleRequested: Desktop.togglePinnedApp(appId)
    }}
    function pinButton() {{ return row.contentItem.children.find(item => item.objectName === "pinApp") }}
    function focusPin() {{ pinButton().forceActiveFocus() }}
    function pinPosition() {{
        const button = pinButton()
        return button.mapToItem(contentItem, button.width / 2, button.height / 2)
    }}
    function showNonApp() {{ row.appId = "" }}
    function togglePinning() {{ Desktop.toggle("launcherPinning") }}
    function clear() {{ Desktop.save({{}}) }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            window.clear()
            QTest.qWait(30)
            QTest.mouseClick(window, Qt.RightButton, Qt.NoModifier, QPoint(50, 25))
            QTest.qWait(30)
            self.assertEqual(window.property("launches"), 0)
            self.assertFalse(window.property("pinned"))
            button = window.findChild(QObject, "pinApp")
            self.assertTrue(button.property("visible"))
            self.assertEqual(button.property("text"), "")
            QTest.mouseClick(window, Qt.RightButton, Qt.NoModifier, window.pinPosition().toPoint())
            self.assertFalse(window.property("pinned"))
            self.assertEqual(window.property("launches"), 0)
            QTest.mouseClick(window, Qt.LeftButton, Qt.NoModifier, window.pinPosition().toPoint())
            self.assertTrue(window.property("pinned"), window.property("pins"))
            self.assertEqual(window.property("launches"), 0)
            QTest.qWait(200)
            QTest.mouseClick(window, Qt.RightButton, Qt.NoModifier, QPoint(50, 25))
            QTest.qWait(30)
            self.assertTrue(window.property("pinned"))
            self.assertEqual(window.property("launches"), 0)
            QTest.mouseClick(window, Qt.LeftButton, Qt.NoModifier, window.pinPosition().toPoint())
            self.assertFalse(window.property("pinned"))
            self.assertTrue(button.property("visible"))
            self.assertEqual(window.property("launches"), 0)
            window.focusPin()
            QTest.keyClick(window, Qt.Key_Space)
            self.assertTrue(window.property("pinned"))
            QTest.keyClick(window, Qt.Key_Space)
            self.assertFalse(window.property("pinned"))
            self.assertEqual(window.property("launches"), 0)
            QTest.keyClick(window, Qt.Key_Space)
            self.assertTrue(window.property("pinned"))
            saved_pins = window.property("pins")
            window.togglePinning()
            self.assertFalse(window.property("pinned"))
            self.assertFalse(button.property("visible"))
            self.assertEqual(window.property("pins"), saved_pins)
            window.togglePinning()
            self.assertTrue(window.property("pinned"))
            self.assertTrue(button.property("visible"))
            self.assertEqual(window.property("launches"), 0)
            QTest.mouseClick(window, Qt.LeftButton, Qt.NoModifier, QPoint(50, 25))
            self.assertEqual(window.property("launches"), 1)
            window.showNonApp()
            self.assertFalse(button.property("visible"))
            QTest.mouseClick(window, Qt.RightButton, Qt.NoModifier, QPoint(50, 25))
            self.assertEqual(window.property("launches"), 1)
            window.close()
            window.deleteLater()

    def test_preferences(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder)
            probe = QQmlComponent(engine)
            probe.setData(b"""
import QtQml
import Yasb
import "settings"
QtObject {
    property bool recovered: Desktop.warning.length > 0
    property bool volume: Desktop.enabled("volume")
    property bool saves: FileStore.data.includes('"volume": false')
    function toggle() { Desktop.toggle("volume") }
    function restore() { Desktop.save({}) }
}
""", QUrl.fromLocalFile(str(YASB / "Probe.qml")))
            self.assertTrue(probe.isReady(), probe.errorString())
            obj = probe.create()
            self.assertTrue(obj.property("recovered"))
            self.assertTrue(obj.property("volume"))
            obj.toggle()
            self.assertFalse(obj.property("volume"))
            self.assertTrue(obj.property("saves"))
            obj.restore()
            self.assertTrue(obj.property("volume"))
            self.assertFalse(obj.property("recovered"))

    def test_qml(self):
        core = YASB_INSTALL_DIR / "core"
        self.assertTrue((core / "qmltypes/Yasb/plugins.qmltypes").exists(),
                        "Install YASB 3 or set YASB_INSTALL_DIR")
        lint = Path(PySide6.__file__).parent / "qmllint.exe"
        subprocess.run([lint, "--ignore-settings", "--max-warnings", "0",
                        "-I", core / "qml", "-I", core / "qmltypes",
                        *sorted(YASB.rglob("*.qml"))], check=True)


if __name__ == "__main__":
    unittest.main()
