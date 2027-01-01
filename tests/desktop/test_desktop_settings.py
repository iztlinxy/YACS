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
    def test_system_probe_retry(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("Process 1.0 Process.qml\n")
            (module / "Process.qml").write_text("""import QtQml
QtObject {
    objectName: "probe"
    property var command
    property string format
    property int timeout
    property var data: null
    property bool running: false
    signal failed(string message)
    signal finished(int code)
    function run() { running = true }
}
""")
            component = QQmlComponent(engine)
            component.setData(f'''
import QtQuick
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Settings.AboutPage {{ width: 600; version: "test" }}
'''.encode(), QUrl())
            page = component.create()
            self.assertIsNotNone(page, component.errorString())
            probe = page.findChild(QObject, "probe")
            retry = page.findChild(QObject, "retrySystemInfo")
            self.assertTrue(probe.property("running"))
            probe.setProperty("running", False)
            probe.failed.emit("Timeout")
            self.assertTrue(retry.property("visible"))
            retry.clicked.emit()
            self.assertTrue(probe.property("running"))
            probe.setProperty("data", {"hostname": "example"})
            probe.setProperty("running", False)
            probe.finished.emit(0)
            self.assertFalse(retry.property("visible"))
            page.deleteLater()

    def test_wifi_disappears_during_join(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("WifiNetworks 1.0 WifiNetworks.qml\nNetworkConnections 1.0 NetworkConnections.qml\n")
            (module / "NetworkConnections.qml").write_text("import QtQml\nQtObject { property var primary: null }")
            (module / "WifiNetworks.qml").write_text("""import QtQml
QtObject {
    objectName: "wifi"
    property bool watching
    property bool available: true
    property bool enabled: true
    property bool connecting: false
    property bool scanning: false
    property string connectingTo: ""
    property string error: ""
    property ListModel networks: ListModel {
        ListElement {
            ssid: ""; hidden: true; secured: false; connected: false
            known: false; autoConnect: false; quality: 90
        }
    }
}
""")
            component = QQmlComponent(engine)
            component.setData(f'''
import QtQuick
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Window {{
    visible: true; width: 600; height: 700
    Settings.NetworkPage {{ objectName: "network"; width: 600; active: true }}
}}
'''.encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            QTest.qWait(30)
            page = window.findChild(QObject, "network")
            wifi = page.findChild(QObject, "wifi")
            listing = page.findChild(QObject, "wifiList")
            next(row for row in listing.childItems() if row.property("hidden")).clicked.emit()
            QTest.qWait(20)
            self.assertTrue(page.property("dialogVisible"))
            ssid = page.findChild(QObject, "hiddenSsid")
            submit = page.findChild(QObject, "joinNetwork")
            self.assertFalse(submit.property("enabled"))
            ssid.setProperty("text", "Example")
            self.assertTrue(submit.property("enabled"))
            wifi.setProperty("available", False)
            QTest.qWait(30)
            self.assertFalse(page.property("dialogVisible"))
            self.assertEqual(ssid.property("text"), "")
            self.assertTrue(page.findChild(QObject, "wifiSettings").property("visible"))
            window.close()
            window.deleteLater()

    def test_shortcuts_page(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Window {{
    width: 640; height: 600; visible: true
    property string matches: JSON.stringify(shortcuts.groups)
    property int columnCount: shortcuts.columnCount
    Flickable {{
        anchors.fill: parent
        contentHeight: shortcuts.implicitHeight
        clip: true
        Settings.ShortcutsPage {{ id: shortcuts; width: parent.width }}
    }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            QTest.qWait(30)
            search = window.findChild(QObject, "shortcutSearch")
            source = window.findChild(QObject, "shortcutSource")

            def entries():
                return [entry for group in json.loads(window.property("matches")) for entry in group["entries"]]

            self.assertGreater(len(entries()), 50)
            source.setProperty("currentIndex", 1)
            self.assertTrue(entries())
            self.assertTrue(all(entry["source"] == "YASB" for entry in entries()))
            source.setProperty("currentIndex", 2)
            self.assertTrue(all(entry["source"] == "GlazeWM" for entry in entries()))
            source.setProperty("currentIndex", 0)
            search.setProperty("text", "alt + shift + b")
            self.assertEqual([entry["keys"] for entry in entries()], [["alt+shift+b"]])
            self.assertIn("Settings", entries()[0]["description"])
            search.setProperty("text", "alt+←")
            self.assertTrue(any("alt+left" in entry["keys"] for entry in entries()))
            search.setProperty("text", "alt+r")
            self.assertTrue(any(entry["mode"] == "resize" for entry in entries()))
            search.setProperty("text", "no_such_shortcut_123")
            self.assertEqual(entries(), [])
            search.setProperty("text", "")
            source.forceActiveFocus()
            QTest.keyClick(window, Qt.Key_F, Qt.ControlModifier)
            self.assertTrue(search.property("activeFocus"))
            for width, columns in ((360, 1), (800, 2), (1200, 3)):
                window.setWidth(width)
                QTest.qWait(30)
                self.assertEqual(window.property("columnCount"), columns)
                for control in (search, source):
                    point = control.mapToScene(control.position() * 0)
                    self.assertGreaterEqual(point.x(), 0)
                    self.assertLessEqual(point.x() + control.width(), width)
            window.close()
            window.deleteLater()

    def test_regional_preferences(self):
        saved = json.dumps({"localeName": "es_MX", "weatherUnits": "imperial",
                            "systemTemperatureUnit": "fahrenheit", "volume": False})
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
    property string temperatureUnit: Desktop.systemTemperatureUnit
    property string saved: FileStore.data
    function change() {{
        Desktop.setRegionLocale("en_GB")
        Desktop.setWeatherUnits("metric")
        Desktop.setSystemTemperatureUnit("celsius")
    }}
    function invalid() {{
        Desktop.setRegionLocale("invalid")
        Desktop.setWeatherUnits("invalid")
        Desktop.setSystemTemperatureUnit("invalid")
    }}
}}
""".encode(), QUrl())
            page = component.create()
            self.assertIsNotNone(page, component.errorString())
            self.assertEqual(page.property("locale"), "es_MX")
            self.assertEqual(page.property("units"), "imperial")
            self.assertEqual(page.property("temperatureUnit"), "fahrenheit")
            engine.globalObject().setProperty("page", engine.newQObject(page))
            engine.evaluate("page.change()")
            self.assertEqual(page.property("locale"), "en_GB")
            self.assertEqual(page.property("units"), "metric")
            self.assertEqual(page.property("temperatureUnit"), "celsius")
            values = json.loads(page.property("saved"))
            self.assertEqual(values["localeName"], "en_GB")
            self.assertEqual(values["weatherUnits"], "metric")
            self.assertEqual(values["systemTemperatureUnit"], "celsius")
            self.assertFalse(values["volume"])
            engine.evaluate("page.invalid()")
            self.assertEqual(json.loads(page.property("saved")), values)
            page.deleteLater()

    def test_bluetooth_settings(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("BluetoothMonitor 1.0 BluetoothMonitor.qml\n")
            (module / "BluetoothMonitor.qml").write_text("""import QtQml
QtObject {
    objectName: "monitor"
    property bool watching
    property bool radioOn: true
    property bool busy: false
    property string error: ""
    property string pending: ""
    property var devices: []
    signal statusChanged()
}
""")
            component = QQmlComponent(engine)
            component.setData(f'''
import QtQuick
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Settings.ConnectedDevicesPage {{ width: 400; active: true }}
'''.encode(), QUrl())
            page = component.create()
            self.assertIsNotNone(page, component.errorString())
            monitor = page.findChild(QObject, "monitor")
            self.assertTrue(monitor.property("watching"))
            self.assertIn("Windows", page.findChild(QObject, "pairInWindows").property("text"))
            page.setProperty("expandedAddress", "device")
            monitor.setProperty("radioOn", False)
            monitor.statusChanged.emit()
            self.assertEqual(page.property("expandedAddress"), "")
            page.setProperty("active", False)
            self.assertFalse(monitor.property("watching"))
            page.deleteLater()

    def test_language_region_controls(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("WeatherForecast 1.0 WeatherForecast.qml\n")
            (module / "WeatherForecast.qml").write_text("""import QtQml
QtObject {
    property string locationId
    property string units
    property string timeFormat
    property bool hideDecimal
    property int forecastDays
    property var location: ({})
    readonly property bool hasLocation: !!location.name
    property bool searching: false
    property string searchError: ""
    property string error: ""
    property var searchResults: []
    property string query: ""
    function search(text) {
        query = text
        searchResults = text.length > 1 ? [{name: "Madrid", region: "Spain", latitude: 40.4, longitude: -3.7}] : []
    }
    function setLocation(place) { location = place }
    function clearLocation() { location = ({}) }
}
""")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb
import "{(YASB / 'settings').as_uri()}"
import "{(YASB / 'modules/settings').as_uri()}" as Settings
import "{(YASB / 'modules/dashboard/performance').as_uri()}" as Performance
Window {{
    width: 680; height: 800; visible: true
    property string saved: FileStore.data
    property bool hasLocation: region.weather.hasLocation
    property string city: region.weather.location.name || ""
    property string query: region.weather.query
    property QtObject provider: region.weather
    property real pageHeight: region.implicitHeight
    Settings.LanguageRegionPage {{ id: region; width: parent.width }}
    Performance.PerformanceChip {{
        objectName: "temperatureChip"
        visible: false
        width: 300; height: 160
        title: "CPU"; modelName: "Test CPU"; usage: 25; temperature: 50
        fallback: "No data"; fallbackPercent: 0
    }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            QTest.qWait(30)
            search = window.findChild(QObject, "weatherCitySearch")
            apply = window.findChild(QObject, "applyWeatherLocation")
            clear = window.findChild(QObject, "clearWeatherLocation")
            self.assertFalse(apply.property("enabled"))
            self.assertFalse(clear.property("enabled"))
            provider = window.property("provider")
            search.setProperty("text", "Ma")
            provider.setProperty("searching", True)
            search.setProperty("text", "Mad")
            search.setProperty("text", "Paris")
            self.assertEqual(window.property("query"), "Ma")
            provider.setProperty("searching", False)
            search.accepted.emit()
            self.assertFalse(window.property("hasLocation"))
            QTest.qWait(20)
            self.assertEqual(window.property("query"), "Paris")
            provider.setProperty("searchError", "Offline")
            search.accepted.emit()
            self.assertFalse(window.property("hasLocation"))
            provider.setProperty("searchError", "")
            search.setProperty("text", "Madrid")
            self.assertEqual(window.property("query"), "Madrid")
            self.assertFalse(window.property("hasLocation"))
            # Enter applies the first search result, using the same location ID as the dashboard.
            search.accepted.emit()
            self.assertEqual(window.property("city"), "Madrid")
            self.assertEqual(search.property("text"), "")
            self.assertTrue(clear.property("enabled"))
            clear.clicked.emit()
            self.assertFalse(window.property("hasLocation"))
            for name, index in [("weatherUnitsChoice", 1), ("systemTemperatureChoice", 1),
                                ("clockFormatChoice", 1)]:
                window.findChild(QObject, name).activated.emit(index)
            saved = json.loads(window.property("saved"))
            self.assertEqual(saved["weatherUnits"], "imperial")
            self.assertEqual(saved["systemTemperatureUnit"], "fahrenheit")
            self.assertTrue(saved["clock24"])
            locale = window.findChild(QObject, "regionLocaleChoice")
            self.assertEqual(locale.property("count"), 7)
            for index, code in enumerate(("en_US", "en_GB", "es_ES", "es_MX", "fr_FR", "de_DE", "pt_BR")):
                locale.activated.emit(index)
                self.assertEqual(json.loads(window.property("saved")).get("localeName", "en_US"), code)
                self.assertEqual(locale.property("currentIndex"), index)
                self.assertIn(code[-2:], locale.property("currentText"))
            chip = window.findChild(QObject, "temperatureChip")
            self.assertTrue(any(child.property("text") == "122 °F" for child in chip.children()))
            window.findChild(QObject, "systemTemperatureChoice").activated.emit(0)
            self.assertTrue(any(child.property("text") == "50 °C" for child in chip.children()))
            for width in (400, 680, 900):
                window.setWidth(width)
                QTest.qWait(30)
                self.assertGreater(window.property("pageHeight"), 0)
                for name in ("regionLocaleChoice", "weatherUnitsChoice", "systemTemperatureChoice", "clockFormatChoice"):
                    choice = window.findChild(QObject, name)
                    point = choice.mapToScene(choice.position() * 0)
                    self.assertGreaterEqual(point.x(), 0)
                    self.assertLessEqual(point.x() + choice.width(), width)
            window.close()
            window.deleteLater()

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
    property string targetScreen: panels.targetScreen
    function connectDisplays(names) {{
        panels.screens = names.map(name => ({{name, width: 1920, height: 1080}}))
    }}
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
            listener = engine.evaluate('page.find("noticeTestWindow")').toQObject()
            self.assertEqual(listener.property("text"), "Listen for test notices")
            listener.clicked.emit()
            self.assertTrue(listener.property("text").startswith("Stop listening"))
            self.assertEqual(json.loads(page.property("saved")), {})
            listener.clicked.emit()
            self.assertEqual(listener.property("text"), "Listen for test notices")
            page.connectDisplays(["A", "B"])
            self.assertEqual(page.property("targetScreen"), "A")
            engine.evaluate('page.find("noticeScreenPanel").checked = true')
            second = engine.evaluate('page.find("noticeDisplay2")').toQObject()
            self.assertTrue(second.property("visible"))
            second.clicked.emit()
            self.assertTrue(second.property("checked"))
            self.assertEqual(page.property("targetScreen"), "B")
            page.connectDisplays(["A"])
            self.assertEqual(page.property("targetScreen"), "A")
            self.assertEqual(json.loads(page.property("saved"))["noticeScreen"], "B")
            page.connectDisplays(["C", "A", "B"])
            self.assertEqual(page.property("targetScreen"), "B")
            engine.evaluate('page.find("noticeDisplay0")').toQObject().clicked.emit()
            self.assertEqual(page.property("targetScreen"), "C")
            self.assertNotIn("noticeScreen", json.loads(page.property("saved")))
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
    property string ordered: JSON.stringify(Apps.catalog(apps, Desktop.activePinnedApps, [], {{}}, {{}}).all)
    property string saved: FileStore.data
    property bool volume: Desktop.enabled("volume")
    function toggle(id) {{ Desktop.togglePinnedApp(id) }}
    function togglePinning() {{ Desktop.toggle("launcherPinning") }}
    function search(query) {{
        const index = Apps.catalog(apps, Desktop.activePinnedApps, [], {{}}, {{}})
        return JSON.stringify(Apps.results(index, query, false, 40).map(item => item.id))
    }}
}}
""".encode(), QUrl())
                obj = component.create()
                self.assertIsNotNone(obj, component.errorString())
                self.assertFalse(obj.property("volume"))
                self.assertEqual([app["id"] for app in json.loads(obj.property("ordered"))],
                                 ["beta", "alpha", "other", "gamma"] if session == 0
                                 else ["gamma", "alpha", "other", "beta"])
                self.assertEqual(json.loads(obj.search("Alpha")), ["alpha", "other"])
                self.assertEqual(json.loads(obj.search("Beta")), ["beta"])
                self.assertEqual(json.loads(obj.search("Calculator")), [])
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
