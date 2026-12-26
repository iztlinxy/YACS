"""Regression tests for the desktop. No live YASB instance or devices required."""

import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

import PySide6
import yaml
from PySide6.QtCore import QObject, QPoint, QPointF, Property, Qt, QUrl, Signal
from PySide6.QtGui import QGuiApplication, QRawFont
from PySide6.QtQml import QJSEngine, QQmlComponent, QQmlEngine
from PySide6.QtQuick import QQuickWindow
from PySide6.QtTest import QTest
from notice_fixtures import notice_engine

ROOT = Path(__file__).resolve().parents[1]
YASB = ROOT / "yasb"
YASB_INSTALL_DIR = Path(os.environ.get("YASB_INSTALL_DIR", r"C:\Program Files\YASB"))
FRAME = yaml.safe_load((YASB / "config.yaml").read_text(encoding="utf-8"))
GLAZE = yaml.safe_load((ROOT / "glazewm/config.yaml").read_text(encoding="utf-8"))
APP = QGuiApplication.instance() or QGuiApplication([])
WALLPAPER_PALETTES = {
    "dark": {
        "frame": "#15325b", "surface": "#172437", "lowest": "#151e2c", "low": "#253347",
        "card": "#2f435f", "control": "#324662", "hover": "#374c6b", "selection": "#374f71",
        "pressed": "#344968", "accent": "#a0c6ff", "secondary": "#a2abd8", "text": "#e7ebf1",
        "muted": "#d9dee6", "ink": "#0f1621", "outline": "#989faa", "divider": "#535e6e",
    },
    "light": {
        "frame": "#cee0fc", "surface": "#f6f9ff", "lowest": "#fcfdff", "low": "#ecf1f9",
        "card": "#e3ebf7", "control": "#d7e3f5", "hover": "#c9dbf7", "selection": "#b4d2ff",
        "pressed": "#abc7f2", "accent": "#0e4799", "secondary": "#4f4e88", "text": "#171d25",
        "muted": "#444d5b", "ink": "#fafcfe", "outline": "#505a6a", "divider": "#8d99ab",
    },
}


def settings_engine(folder, initial_data="invalid"):
    # Load the real singletons against an in-memory store, never the user profile.
    module = Path(folder) / "Yasb"
    module.mkdir()
    (module / "qmldir").write_text("module Yasb\nsingleton FileStore 1.0 FileStore.qml\n")
    (module / "FileStore.qml").write_text("""pragma Singleton
import QtQml
QtObject {
    property string data: INITIAL_DATA
    property bool managed: true
    function exists(path) { return managed }
    function resolve(path) { return path }
    function read(path) { return data }
    function write(path, text) { data = text; return true }
}
""".replace("INITIAL_DATA", json.dumps(initial_data)))
    engine = QQmlEngine()
    engine.addImportPath(folder)
    return engine


def launcher_engine(folder):
    engine = settings_engine(folder)
    module = Path(folder) / "Yasb"
    with (module / "qmldir").open("a") as file:
        file.write("WallpaperThumbnail 1.0 WallpaperThumbnail.qml\n")
    (module / "WallpaperThumbnail.qml").write_text("""import QtQml
QtObject {
    property string path
    property size size
    readonly property url source: ""
}
""")
    module = module / "Bar"
    module.mkdir()
    (module / "qmldir").write_text("module Yasb.Bar\nBarBase 1.0 BarBase.qml\n")
    (module / "BarBase.qml").write_text("""import QtQml
QtObject {
    property var theme: ({ colors: { selected: "#333333", hover: "#222222", text: "#ffffff" } })
}
""")
    return engine


def copy_service(folder, name):
    # Use the real registration without loading other services that need native types.
    source = YASB / "services"
    entry = next(line for line in (source / "qmldir").read_text(encoding="utf-8").splitlines()
                 if len(line.split()) >= 3 and line.split()[-3] == name)
    feature_dir = Path(entry.split()[-1]).parent
    destination = Path(folder) / "services"
    destination.mkdir(exist_ok=True)
    with (destination / "qmldir").open("a", encoding="utf-8") as file:
        file.write(entry + "\n")
    shutil.copytree(source / feature_dir, destination / feature_dir)


def wallhaven_engine(folder):
    engine = settings_engine(folder, "{}")
    module = Path(folder) / "Yasb"
    with (module / "qmldir").open("a") as file:
        file.write("Process 1.0 Process.qml\n")
    (module / "Process.qml").write_text("""import QtQml
QtObject {
    property var command: []
    property string format
    property int timeout
    property bool running: false
    property string output: ""
    signal finished(int code)
    signal failed(string message)
    function run() { running = true }
    function complete(text) { output = text; running = false; finished(0) }
}
""")
    services = Path(folder) / "services"
    services.mkdir()
    (services / "qmldir").write_text("singleton WallpaperCatalog 1.0 WallpaperCatalog.qml\n")
    (services / "WallpaperCatalog.qml").write_text("""pragma Singleton
import QtQml
QtObject {
    property string applied: ""
    property int refreshes: 0
    function refresh() { refreshes++ }
    function imageUrl(path) { return path }
    function applyWallpaper(path) { if (path === "cannot-apply") return false; applied = path; return true }
}
""")
    copy_service(folder, "Wallhaven")
    for name in ("settings", "components", "modules/settings"):
        shutil.copytree(YASB / name, Path(folder) / name)
    return engine


class DesktopTests(unittest.TestCase):
    def test_notice_events(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = notice_engine(folder, settings_engine, copy_service, YASB)
            component = QQmlComponent(engine)
            component.setData(b'''
import QtQml
import Yasb
import "services"
import "settings"
QtObject { property var notices: Notices; property var events: NoticeEvents; property var utilities: Utilities; property var preferences: Desktop; property var plans: PowerPlans }
''', QUrl.fromLocalFile(str(Path(folder) / "NoticesProbe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            notices = probe.property("notices")
            engine.evaluate('probe.events.notifications.notifications = [{id: 1, title: "Old", body: "Existing", time: 1}]; probe.events.startup.stop(); probe.events.startup.triggered()')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.events.notifications.notifications = [{id: 2, title: "Message", body: "New body", appName: "Mail", time: Date.now()}, ...probe.events.notifications.notifications]')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Message")
            engine.evaluate("probe.events.syncNotifications()")
            self.assertEqual(len(notices.property("pending").toVariant()), 0)
            engine.evaluate("probe.events.activate(probe.notices.current)")
            self.assertEqual(engine.evaluate("probe.events.notifications.lastActivated").toInt(), 2)
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.events.focusMode.active = true; probe.events.focusMode.statusChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Do not disturb enabled")
            engine.evaluate('probe.notices.clear(); probe.events.notifications.notifications = [{id: 3, title: "Silenced", time: Date.now()}]')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.events.focusMode.active = false; probe.events.focusMode.statusChanged(); probe.notices.clear(); probe.events.syncNotifications()')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.utilities.obsStarting = true')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.utilities.recorder.recording = {active: true, paused: false}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording started")
            engine.evaluate('probe.notices.clear(); probe.utilities.recorder.obsChanged()')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.utilities.recorder.recording = {active: true, paused: true}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording paused")
            engine.evaluate('probe.utilities.recorder.recording = {active: true, paused: false}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording resumed")
            engine.evaluate('probe.utilities.recorder.recording = {active: false}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording stopped")
            engine.evaluate('probe.notices.clear(); probe.utilities.recorder.connected = false; probe.utilities.recorder.obsChanged(); probe.utilities.obsStarting = false; probe.utilities.obsStarting = true; probe.utilities.recorder.connected = true; probe.utilities.recorder.recording = {active: true}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording started")
            engine.evaluate('probe.notices.clear(); probe.utilities.obsStartMessage = "OBS Studio was not found."')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording unavailable")
            engine.evaluate('probe.notices.clear(); probe.utilities.areaRecorderOpened()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Area recording")
            engine.evaluate('probe.notices.clear(); probe.utilities.awake.running = true')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Keep awake enabled")
            engine.evaluate('probe.utilities.awake.running = false; probe.utilities.awake.failed("Stopped")')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Keep awake disabled")
            engine.evaluate('probe.notices.clear(); probe.events.bindingMode.active = true; probe.events.bindingMode.displayName = "Resize"; probe.events.bindingMode.bindingModeChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.body").toString(), "Resize mode enabled.")
            engine.evaluate('probe.notices.clear(); probe.plans.activeId = "performance"; probe.plans.changed()')
            self.assertEqual(engine.evaluate("probe.notices.current.body").toString(), "High performance")
            engine.evaluate('probe.notices.clear(); probe.preferences.toggle("darkTheme")')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Light theme enabled")
            engine.evaluate('probe.preferences.toggle("eventBanners")')
            self.assertIsNone(notices.property("current"))
            engine.evaluate('probe.notices.post("Hidden", "", "")')
            self.assertIsNone(notices.property("current"))
            probe.deleteLater()

    def test_notice_host(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = notice_engine(folder, settings_engine, copy_service, YASB)
            component = QQmlComponent(engine)
            component.setData(b'''
import QtQuick
import "services"
import "modules/controls" as Controls
Window {
    width: 640; height: 180; visible: true
    property var notices: Notices
    property var utilities: Utilities
    Item { id: anchorItem; Controls.NoticeHost { anchor: anchorItem } }
}
''', QUrl.fromLocalFile(str(Path(folder) / "NoticeHostProbe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            engine.evaluate('probe.notices.post("Recording started", "Recording…", "")')
            QTest.qWait(20)
            banner = probe.findChild(QObject, "noticeWindow")
            card = probe.findChild(QObject, "noticeBanner")
            self.assertTrue(banner.property("visible"))
            self.assertTrue(banner.flags() & Qt.WindowDoesNotAcceptFocus)
            QTest.qWait(1550)
            engine.evaluate('probe.notices.clear(); probe.utilities.recorder.recording = {active: true}; probe.utilities.recorder.obsChanged()')
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Recording started")
            card.setProperty("expanded", True)
            self.assertTrue(probe.property("notices").property("paused"))
            probe.setProperty("visible", False)
            self.assertFalse(banner.property("visible"))
            self.assertFalse(probe.property("notices").property("paused"))
            engine.evaluate("probe.notices.clear()")
            probe.deleteLater()

    def test_notice_queue_and_card(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = notice_engine(folder, settings_engine, copy_service, YASB)
            component = QQmlComponent(engine)
            component.setData(b'''
import QtQuick
import "services"
import "modules/controls" as Controls
Window {
    width: 500; height: 260; visible: true
    property var notices: Notices
    Controls.NoticeCard {
        objectName: "noticeCard"; width: parent.width
        notice: Notices.current
        onDismissed: Notices.dismiss()
    }
}
''', QUrl.fromLocalFile(str(Path(folder) / "NoticeCardProbe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            engine.evaluate('probe.notices.post("Recording started", "Recording…", "", {key: "recording"})')
            QTest.qWait(20)
            self.assertEqual(probe.findChild(QObject, "noticeTitle").property("text"), "Recording started")
            engine.evaluate('probe.notices.post("Paused", "A long body ".repeat(30), "", {key: "recording"})')
            self.assertEqual(engine.evaluate("probe.notices.pending.length").toInt(), 0)
            card = probe.findChild(QObject, "noticeCard")
            collapsed = card.property("implicitHeight")
            probe.findChild(QObject, "noticeExpand").clicked.emit()
            QTest.qWait(20)
            self.assertTrue(card.property("expanded"))
            self.assertGreater(card.property("implicitHeight"), collapsed)
            for index in range(8):
                engine.evaluate(f'probe.notices.post("Event {index}", "Body", "")')
            self.assertEqual(engine.evaluate("probe.notices.pending.length").toInt(), 5)
            probe.findChild(QObject, "noticeDismiss").clicked.emit()
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Event 3")
            engine.evaluate('probe.notices.clear(); probe.notices.expiry.interval = 20; probe.notices.post("Wait", "", ""); probe.notices.paused = true')
            QTest.qWait(40)
            self.assertEqual(engine.evaluate("probe.notices.current.title").toString(), "Wait")
            engine.evaluate('probe.notices.paused = false')
            QTest.qWait(50)
            self.assertIsNone(probe.property("notices").property("current"))
            probe.close()
            probe.deleteLater()

    def test_wallhaven_workflow(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = wallhaven_engine(folder)
            component = QQmlComponent(engine)
            component.setData(b"""
import QtQuick
import Yasb
import "modules/settings" as Settings
import "services"
Window {
    id: window
    width: 640; height: 540
    visible: true
    property var store: FileStore
    property var monitor: Wallhaven
    property var catalog: WallpaperCatalog
    property bool back: false
    Settings.WallpaperGallery { objectName: "gallery"; width: parent.width; height: parent.height; onBackRequested: window.back = true }
}
""", QUrl.fromLocalFile(str(Path(folder) / "Probe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            monitor = probe.property("monitor")
            search = engine.evaluate("probe.monitor.searchJob").toQObject()
            download = engine.evaluate("probe.monitor.downloadJob").toQObject()
            thumbnail_job = engine.evaluate("probe.monitor.thumbnailJob").toQObject()
            throttle = engine.evaluate("probe.monitor.throttle").toQObject()
            thumbnail = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNwaDjwHwAFBAKAPJ4DgAAAAABJRU5ErkJggg=="
            items = [{"id": key, "resolution": "2560x1440", "size": 1048576, "thumbnail": thumbnail}
                     for key in ("abc123", "def456", "ghi789", "jkl012", "mno345", "pqr678", "stu901", "vwx234")]
            response = json.dumps({"items": items, "page": 1, "lastPage": 2, "total": 26})
            self.assertTrue(monitor.property("searching"))
            self.assertNotIn("-Query", search.property("command").toVariant())
            search.complete(response)
            throttle.stop()
            QTest.qWait(20)
            grid = probe.findChild(QObject, "wallhavenResults")
            self.assertEqual(grid.property("count"), 4)
            self.assertFalse(grid.property("interactive"))
            grid.setProperty("currentIndex", 1)
            thumbnail_job.complete(json.dumps({"id": "abc123", "path": thumbnail}))
            QTest.qWait(20)
            self.assertEqual(engine.evaluate("probe.monitor.thumbnails.abc123").toString(), thumbnail)
            self.assertEqual(grid.property("currentIndex"), 1)
            self.assertEqual(engine.evaluate("probe.monitor.thumbnailId").toString(), "def456")
            thumbnail_job.complete(json.dumps({"id": "def456", "path": thumbnail}))
            self.assertEqual(grid.property("currentIndex"), 1)
            grid.property("currentItem").clicked.emit()
            QTest.qWait(20)
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            self.assertTrue(probe.findChild(QObject, "gallery").property("dialogVisible"))
            preview_job = engine.evaluate("probe.monitor.previewJob").toQObject()
            self.assertTrue(preview_job.property("running"))
            preview_job.complete(json.dumps({"id": "def456", "path": thumbnail}))
            self.assertEqual(engine.evaluate("probe.monitor.previews.def456").toString(), thumbnail)
            probe.findChild(QObject, "wallhavenZoomActual").clicked.emit()
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("actualSize"))
            probe.findChild(QObject, "wallhavenZoomFit").clicked.emit()
            self.assertFalse(probe.findChild(QObject, "wallhavenViewer").property("actualSize"))
            probe.findChild(QObject, "wallhavenPreviewNext").clicked.emit()
            self.assertEqual(grid.property("currentIndex"), 2)
            probe.findChild(QObject, "wallhavenPreviewPrevious").clicked.emit()
            self.assertEqual(grid.property("currentIndex"), 1)
            throttle.stop()
            probe.findChild(QObject, "wallhavenViewerApply").setProperty("checked", True)
            probe.findChild(QObject, "wallhavenViewerDownload").clicked.emit()
            QTest.qWait(20)
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("editing"))
            self.assertTrue(probe.findChild(QObject, "wallhavenViewerApply").property("checked"))
            probe.findChild(QObject, "wallhavenViewerBack").clicked.emit()
            QTest.qWait(20)
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            self.assertFalse(probe.findChild(QObject, "wallhavenViewer").property("editing"))
            probe.findChild(QObject, "wallhavenViewCrop").clicked.emit()
            QTest.keyClick(probe, Qt.Key_Escape)
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            self.assertFalse(probe.findChild(QObject, "wallhavenViewer").property("editing"))
            QTest.keyClick(probe, Qt.Key_Escape)
            QTest.qWait(20)
            self.assertFalse(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            throttle.stop()
            probe.findChild(QObject, "wallhavenQuery").setProperty("text", "space & mountains")
            probe.findChild(QObject, "wallhavenCategory").setProperty("currentIndex", 2)
            probe.findChild(QObject, "wallhavenSorting").setProperty("currentIndex", 1)
            probe.findChild(QObject, "wallhavenSearch").clicked.emit()
            args = search.property("command").toVariant()
            self.assertTrue(args[0].endswith("WallhavenClient.exe"))
            self.assertNotIn("powershell.exe", args)
            self.assertEqual(args[args.index("-Query") + 1], "space & mountains")
            self.assertNotIn("-Resolution", args)
            self.assertEqual(args[args.index("-Categories") + 1], "010")
            self.assertEqual(args[args.index("-Sorting") + 1], "relevance")
            search.complete(response)
            throttle.stop()
            QTest.qWait(20)
            probe.findChild(QObject, "wallhavenNext").clicked.emit()
            args = search.property("command").toVariant()
            self.assertEqual(args[args.index("-Page") + 1], "1")
            self.assertFalse(monitor.property("searching"))
            self.assertEqual(monitor.property("page"), 2)
            self.assertEqual(engine.evaluate("probe.monitor.results[0].id").toString(), "mno345")
            self.assertNotIn("-Resolution", args)
            self.assertEqual(args[args.index("-Categories") + 1], "010")
            self.assertEqual(args[args.index("-Sorting") + 1], "relevance")
            probe.findChild(QObject, "wallhavenPrevious").clicked.emit()
            QTest.qWait(20)
            grid.setProperty("currentIndex", 1)
            probe.findChild(QObject, "wallhavenDownload").clicked.emit()
            self.assertFalse(monitor.property("downloading"))
            self.assertTrue(probe.findChild(QObject, "wallhavenViewer").property("visible"))
            probe.findChild(QObject, "wallhavenCloseViewer").clicked.emit()
            self.assertFalse(monitor.property("downloading"))
            probe.findChild(QObject, "wallhavenDownload").clicked.emit()
            probe.findChild(QObject, "wallhavenKeepOriginal").clicked.emit()
            self.assertFalse(monitor.property("downloading"))
            self.assertFalse(probe.findChild(QObject, "wallhavenCropWidth").property("enabled"))
            probe.findChild(QObject, "wallhavenCropHeight").setProperty("text", "0")
            self.assertTrue(probe.findChild(QObject, "wallhavenViewerDownload").property("enabled"))
            probe.findChild(QObject, "wallhavenViewerDownload").clicked.emit()
            self.assertTrue(monitor.property("downloading"))
            self.assertNotIn("-Width", download.property("command").toVariant())
            self.assertFalse(probe.findChild(QObject, "wallhavenApply").property("enabled"))
            grid.setProperty("currentIndex", 0)
            download.complete(json.dumps({"id": "def456", "path": "saved-def.png"}))
            self.assertEqual(probe.property("catalog").property("applied"), "")
            self.assertEqual(monitor.property("savedPath"), "saved-def.png")
            throttle.stop()
            probe.findChild(QObject, "wallhavenApply").clicked.emit()
            throttle.stop()
            self.assertFalse(monitor.property("downloading"))
            probe.findChild(QObject, "wallhavenCropWidth").setProperty("text", "1920")
            probe.findChild(QObject, "wallhavenCropHeight").setProperty("text", "0")
            self.assertFalse(probe.findChild(QObject, "wallhavenViewerDownload").property("enabled"))
            probe.findChild(QObject, "wallhavenCropHeight").setProperty("text", "1200")
            frame = probe.findChild(QObject, "wallhavenCropFrame")
            QTest.qWait(20)
            point = frame.mapToScene(QPointF(frame.width() / 2, frame.height() / 2))
            drag_start = QPoint(round(point.x()), round(point.y()))
            drag_end = QPoint(drag_start.x() + 10, drag_start.y())
            QTest.mousePress(probe, Qt.LeftButton, Qt.NoModifier, drag_start)
            QTest.mouseMove(probe, drag_end, 10)
            QTest.mouseRelease(probe, Qt.LeftButton, Qt.NoModifier, drag_end)
            self.assertGreater(probe.findChild(QObject, "wallhavenViewer").property("cropX"), 0.5)
            probe.findChild(QObject, "wallhavenCenterCrop").clicked.emit()
            frame.forceActiveFocus()
            QTest.keyClick(probe, Qt.Key_Right)
            self.assertAlmostEqual(probe.findChild(QObject, "wallhavenViewer").property("cropX"), 0.52)
            probe.findChild(QObject, "wallhavenCenterCrop").clicked.emit()
            self.assertEqual(probe.findChild(QObject, "wallhavenViewer").property("cropX"), 0.5)
            frame.forceActiveFocus()
            QTest.keyClick(probe, Qt.Key_Right)
            probe.findChild(QObject, "wallhavenViewerDownload").clicked.emit()
            args = download.property("command").toVariant()
            self.assertEqual(args[args.index("-Width") + 1], "1920")
            self.assertEqual(args[args.index("-Height") + 1], "1200")
            self.assertEqual(args[args.index("-CropX") + 1], "0.52")
            self.assertEqual(args[args.index("-CropY") + 1], "0.5")
            grid.setProperty("currentIndex", 1)
            download.complete(json.dumps({"id": "abc123", "path": "saved-abc.png"}))
            self.assertEqual(probe.property("catalog").property("applied"), "saved-abc.png")
            self.assertEqual(probe.property("catalog").property("refreshes"), 2)
            throttle.stop()
            probe.findChild(QObject, "wallhavenDownload").clicked.emit()
            throttle.stop()
            probe.findChild(QObject, "wallhavenSizePreset").activated.emit(3)
            self.assertEqual(probe.findChild(QObject, "wallhavenCropWidth").property("text"), "2560")
            self.assertEqual(probe.findChild(QObject, "wallhavenCropHeight").property("text"), "1600")
            probe.findChild(QObject, "wallhavenViewerApply").setProperty("checked", True)
            self.assertIn("apply", probe.findChild(QObject, "wallhavenViewerDownload").property("text"))
            probe.findChild(QObject, "wallhavenViewerApply").setProperty("checked", False)
            probe.findChild(QObject, "wallhavenCropWidth").setProperty("text", "2560")
            probe.findChild(QObject, "wallhavenCropHeight").setProperty("text", "1440")
            probe.findChild(QObject, "wallhavenViewerDownload").clicked.emit()
            self.assertFalse(engine.evaluate("probe.monitor.pendingDownload.apply").toBool())
            download.complete(json.dumps({"id": "def456", "path": "saved-def-crop.png"}))
            self.assertEqual(monitor.property("savedPath"), "saved-def-crop.png")
            self.assertEqual(probe.property("catalog").property("applied"), "saved-abc.png")
            throttle.stop()
            probe.findChild(QObject, "wallhavenApply").clicked.emit()
            throttle.stop()
            probe.findChild(QObject, "wallhavenKeepOriginal").clicked.emit()
            probe.findChild(QObject, "wallhavenViewerDownload").clicked.emit()
            download.complete(json.dumps({"id": "def456", "path": "cannot-apply"}))
            self.assertIn("Windows", monitor.property("downloadError"))
            throttle.stop()
            probe.findChild(QObject, "wallhavenSearch").clicked.emit()
            search.complete(json.dumps({"error": "Rate limited", "retryAfter": 60}))
            self.assertEqual(monitor.property("error"), "Rate limited")
            self.assertFalse(monitor.property("ready"))
            self.assertEqual(throttle.property("interval"), 60000)
            throttle.stop()
            probe.findChild(QObject, "wallhavenSearch").clicked.emit()
            search.complete("null")
            self.assertIn("readable", monitor.property("error"))
            throttle.stop()
            probe.findChild(QObject, "wallhavenSearch").clicked.emit()
            search.complete(json.dumps({"items": [], "page": 1, "lastPage": 1, "total": 0}))
            self.assertEqual(monitor.property("error"), "")
            self.assertEqual(grid.property("count"), 0)
            engine.evaluate('probe.monitor.searchJob.failed("Failed to start")')
            self.assertIn("connection", monitor.property("error"))
            probe.property("store").setProperty("managed", False)
            search.failed.emit("Failed to start")
            self.assertIn("service is missing", monitor.property("error"))
            probe.property("store").setProperty("managed", True)
            probe.findChild(QObject, "backFromWallpapers").clicked.emit()
            self.assertTrue(probe.property("back"))
            probe.deleteLater()

    def test_wallhaven_pagination_and_preview(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = wallhaven_engine(folder)
            component = QQmlComponent(engine)
            component.setData(b'''
import QtQml
import "services"
QtObject { property var monitor: Wallhaven }
''', QUrl.fromLocalFile(str(Path(folder) / "Pagination.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            monitor = probe.property("monitor")
            search = engine.evaluate("probe.monitor.searchJob").toQObject()
            throttle = engine.evaluate("probe.monitor.throttle").toQObject()
            items = [{"id": f"{i:06x}", "resolution": "1920x1080", "size": 1024} for i in range(26)]
            first = json.dumps({"items": items[:24], "page": 1, "lastPage": 2, "total": 26, "pageSize": 24})
            engine.evaluate('probe.monitor.search("", "", "111", "date_added", 1)')
            search.complete(first)
            throttle.stop()
            self.assertEqual(monitor.property("lastPage"), 7)
            seen = []
            for page in range(1, 7):
                engine.evaluate(f'probe.monitor.search("", "", "111", "date_added", {page})')
                self.assertFalse(search.property("running"))
                batch = monitor.property("results").toVariant()
                self.assertEqual(len(batch), 4)
                seen.extend(item["id"] for item in batch)
            self.assertEqual(seen, [item["id"] for item in items[:24]])
            engine.evaluate('probe.monitor.search("", "", "111", "date_added", 7)')
            args = search.property("command").toVariant()
            self.assertEqual(args[args.index("-Page") + 1], "2")
            search.complete(json.dumps({"items": items[24:], "page": 2, "lastPage": 2, "total": 26, "pageSize": 24}))
            throttle.stop()
            self.assertEqual(monitor.property("results").toVariant(), items[24:])
            engine.evaluate('probe.monitor.search("", "", "111", "date_added", 6)')
            args = search.property("command").toVariant()
            self.assertEqual(args[args.index("-Page") + 1], "1")
            search.complete(first)
            throttle.stop()
            self.assertEqual(monitor.property("results").toVariant(), items[20:24])
            engine.evaluate('probe.monitor.search("", "", "100", "date_added", 1)')
            self.assertTrue(search.property("running"))
            search.complete(first)
            throttle.stop()
            preview = engine.evaluate("probe.monitor.previewJob").toQObject()
            engine.evaluate('probe.monitor.preview({id: "000000"})')
            engine.evaluate('probe.monitor.preview({id: "000001"})')
            preview.complete(json.dumps({"id": "000000", "path": "first.png"}))
            throttle.stop()
            QTest.qWait(20)
            self.assertEqual(monitor.property("loadingPreviewId"), "000001")
            self.assertEqual(engine.evaluate("probe.monitor.previews['000000']").toString(), "first.png")
            preview.complete(json.dumps({"error": "Rate limited", "retryAfter": 60}))
            self.assertEqual(monitor.property("previewError"), "Rate limited")
            self.assertFalse(monitor.property("ready"))
            engine.evaluate('probe.monitor.preview({id: "000000"})')
            self.assertFalse(preview.property("running"))
            engine.evaluate("probe.monitor.preview(null)")
            self.assertEqual(monitor.property("previewId"), "")
            probe.deleteLater()

    def test_wallpaper_apply(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder)
            engine.addImportPath(str(YASB_INSTALL_DIR / "core/qml"))
            module = Path(folder) / "Yasb"
            with (module / "qmldir").open("a") as file:
                file.write("WallpaperLibrary 1.0 WallpaperLibrary.qml\nProcess 1.0 Process.qml\n"
                           "singleton Environment 1.0 Environment.qml\n")
            (module / "Environment.qml").write_text(
                'pragma Singleton\nimport QtQml\nQtObject { function value(key) { return "" } }\n')
            (module / "FileStore.qml").write_text("""pragma Singleton
import QtQml
QtObject {
    property string data: "{}"
    function exists(path) { return path !== "missing" }
    function resolve(path) { return path }
    function read(path) { return data }
    function write(path, text) { data = text; return true }
}
""")
            (module / "WallpaperLibrary.qml").write_text("""import QtQml
QtObject {
    property var folders
    property string transition
    property int transitionDuration
    property string applied: ""
    property var images: []
    property int screenWallpaperIndex: -1
    property bool scanning: false
    signal currentChanged
    signal wallpaperSet(string path)
    function refresh() {}
    function currentIndex(screenName) { return screenWallpaperIndex }
    function setWallpaper(path) {
        if (path === "unsupported") return false
        applied = path
        currentChanged()
        wallpaperSet(path)
        return true
    }
}
""")
            (module / "Process.qml").write_text("""import QtQml
QtObject {
    property var command
    property int timeout
    property string format
    property bool running: false
    property string output: ""
    property string errorOutput: ""
    signal finished(int code)
    signal failed(string message)
    function run() { running = true }
    function complete(code) { running = false; finished(code) }
}
""")
            shutil.copytree(YASB / "settings", Path(folder) / "settings")
            shutil.copytree(YASB / "themes", Path(folder) / "themes")
            shutil.copytree(YASB / "components", Path(folder) / "components")
            shutil.copytree(YASB / "modules/settings", Path(folder) / "modules/settings")
            copy_service(folder, "WallpaperCatalog")
            copy_service(folder, "Wallhaven")
            component = QQmlComponent(engine)
            component.setData(b"""
import QtQuick
import Yasb
import "modules/settings" as Settings
import "services"
import "settings"
Item {
    width: 620
    property alias appearance: stylePage
    readonly property var catalog: WallpaperCatalog
    readonly property var palette: Desktop.wallpaperPalette
    readonly property var lightPalette: Caelestia.lightPalette
    readonly property var darkPalette: Caelestia.darkPalette
    readonly property bool savedDarkTheme: JSON.parse(FileStore.data).darkTheme ?? true
    readonly property Loader theme: Loader { source: "themes/yasb.qml" }
    readonly property color frame: theme.item.bar.background
    readonly property color primary: theme.item.colors.accent
    readonly property color secondary: Caelestia.secondary
    readonly property color surface: theme.item.colors.background
    readonly property color selection: theme.item.colors.selected
    readonly property color card: theme.item.colors.card
    readonly property color pressed: theme.item.colors.pressed
    function setLegacyAccent(accent) { Desktop.save(Object.assign({}, Desktop.overrides, { accent })) }
    Settings.WallpaperPage {
        id: stylePage
        width: parent.width
        viewportHeight: 400
        screenName: "Screen"
        theme: parent.theme
    }
}
""", QUrl.fromLocalFile(str(Path(folder) / "PaletteProbe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, "\n".join(error.toString() for error in component.errors()))
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            engine.globalObject().setProperty("wallpaperPalettes", engine.evaluate(f"({json.dumps(WALLPAPER_PALETTES)})"))
            for name in ("darkTheme", "darkPalette", "lightPalette", "paletteToggle"):
                item = probe.findChild(QObject, name)
                self.assertIsNotNone(item, name)
                engine.globalObject().setProperty(name, engine.newQObject(item))
            checks = engine.evaluate("""(() => {
                const catalog = probe.catalog, path = "C:/Wall papers/a $name & b.png"
                const lastArgument = process => process.command[process.command.length - 1]
                const originalFrameBlue = probe.frame.b
                let result = { missing: catalog.applyWallpaper("missing") }
                catalog.readPalette()
                result.startupReadsCurrent = catalog.paletteReader.command.length === 1
                    && catalog.paletteReader.command[0].endsWith("/wallpapers/Read-WallpaperPalette.exe")
                let emitted = ""
                catalog.wallpaperSet.connect(value => emitted = value)
                result.accepted = catalog.applyWallpaper(path)
                result.nativeImmediate = catalog.applied === path && catalog.transition === ""
                    && catalog.transitionDuration === 0
                result.emitted = emitted
                catalog.paletteReader.output = JSON.stringify(wallpaperPalettes)
                catalog.paletteReader.complete(0)
                result.staleDiscarded = probe.palette === null
                catalog.readPalette()
                result.extractsSelectedPath = catalog.paletteReader.command.length === 2
                    && catalog.paletteReader.command[0].endsWith("/wallpapers/Read-WallpaperPalette.exe")
                    && lastArgument(catalog.paletteReader) === path
                catalog.paletteReader.output = JSON.stringify(wallpaperPalettes) + "\\r\\n"
                catalog.paletteReader.complete(0)
                result.waitsForWallpaper = probe.palette === null && catalog.wallpaperSettle.running
                catalog.wallpaperSettle.stop()
                catalog.publishPalette()
                result.frameAdapts = probe.frame.b > probe.frame.r && probe.frame.b - originalFrameBlue > 0.08
                result.tonalRoles = [probe.frame, probe.surface, probe.card, probe.selection, probe.pressed, probe.primary]
                    .map(String).join(",")
                result.secondaryStaysWithinFamily = probe.secondary.b > probe.secondary.r
                result.palettesCollapsed = !paletteToggle.checked && !darkPalette.visible && !lightPalette.visible
                paletteToggle.toggle()
                result.bothPalettes = darkPalette.visible && lightPalette.visible && darkPalette.active
                    && !lightPalette.active && darkPalette.colors.accent.toString() === probe.primary.toString()
                paletteToggle.toggle()
                result.palettesHiddenAgain = !darkPalette.visible && !lightPalette.visible
                darkTheme.clicked()
                result.lightTheme = !probe.savedDarkTheme && !darkTheme.selected && lightPalette.active
                    && !darkPalette.active && probe.frame.toString() === probe.lightPalette.frame.toString()
                    && probe.primary.toString() === probe.lightPalette.accent.toString()
                    && probe.surface.hslLightness > 0.9 && probe.lightPalette.text.hslLightness < 0.2
                    && !catalog.paletteReader.running
                result.lightIgnoresLegacyAccents = ["rose", "sage", "peach"].every(accent => {
                    probe.setLegacyAccent(accent)
                    return lightPalette.active && probe.primary.toString() === wallpaperPalettes.light.accent
                        && probe.frame.toString() === wallpaperPalettes.light.frame
                })
                darkTheme.clicked()
                result.darkIgnoresLegacyAccents = ["rose", "sage", "peach"].every(accent => {
                    probe.setLegacyAccent(accent)
                    return darkPalette.active && probe.primary.toString() === wallpaperPalettes.dark.accent
                        && probe.frame.toString() === wallpaperPalettes.dark.frame
                })
                catalog.requestPalette(path)
                catalog.readPalette()
                catalog.paletteReader.output = JSON.stringify({ dark: wallpaperPalettes.dark })
                catalog.paletteReader.complete(0)
                result.incompletePalette = probe.palette === null && probe.primary.toString() === "#ffb0ca"
                darkTheme.clicked()
                result.lightFallback = probe.primary.toString() === "#7f2749" && probe.frame.toString() === "#f9d4dd"
                result.nativeFailure = !catalog.applyWallpaper("unsupported") && catalog.applied === path
                catalog.applyWallpaper("first")
                catalog.readPalette()
                catalog.paletteReader.output = JSON.stringify(wallpaperPalettes)
                catalog.paletteReader.complete(0)
                catalog.applyWallpaper("second")
                catalog.applyWallpaper("last")
                result.latestApplied = catalog.applied === "last" && catalog.paletteRequest.path === "last"
                catalog.readPalette()
                catalog.paletteReader.output = JSON.stringify({
                    dark: Object.assign({}, wallpaperPalettes.dark, { accent: "#00ff00" }),
                    light: wallpaperPalettes.light
                })
                catalog.paletteReader.complete(0)
                result.supersededPalette = probe.palette === null && catalog.wallpaperSettle.running
                catalog.images = [{ name: "First", path: "C:/Wall papers/first.png" },
                                  { name: "Current", path: path }]
                catalog.screenWallpaperIndex = 1
                const current = catalog.currentPathForScreen("Screen")
                const listed = catalog.choices(current.toUpperCase().split("/").join(String.fromCharCode(92)))
                result.currentInLibrary = current === path && listed.index === 1
                    && listed.items.length === 2 && listed.previewPath === ""
                const external = catalog.choices("D:/Pictures/current.png")
                result.currentOutsideLibrary = external.index === 0 && external.items.length === 3
                    && external.items[0].path === external.previewPath && external.items[2].path === path
                const empty = catalog.choices("")
                result.noCurrent = empty.index === -1 && empty.items.length === 2
                return JSON.stringify(result)
            })()""")
            self.assertFalse(checks.isError(), checks.toString())
            self.assertEqual(json.loads(checks.toString()), {
                "missing": False, "accepted": True,
                "nativeImmediate": True,
                "emitted": "C:/Wall papers/a $name & b.png",
                "nativeFailure": True, "latestApplied": True,
                "startupReadsCurrent": True, "staleDiscarded": True, "extractsSelectedPath": True,
                "waitsForWallpaper": True, "palettesCollapsed": True, "bothPalettes": True,
                "palettesHiddenAgain": True, "lightTheme": True,
                "lightIgnoresLegacyAccents": True, "darkIgnoresLegacyAccents": True, "frameAdapts": True,
                "tonalRoles": "#15325b,#172437,#2f435f,#374f71,#344968,#a0c6ff",
                "secondaryStaysWithinFamily": True,
                "incompletePalette": True, "lightFallback": True,
                "supersededPalette": True,
                "currentInLibrary": True, "currentOutsideLibrary": True, "noCurrent": True,
            })
            QTest.qWait(550)
            self.assertTrue(engine.evaluate('probe.palette?.dark.accent.toString() === "#00ff00"').toBool())
            self.assertIsNone(probe.findChild(QObject, "wallpaperGallery"))
            appearance = probe.findChild(QObject, "wallpaperAppearance")
            self.assertTrue(appearance.property("visible"))
            probe.findChild(QObject, "paletteToggle").toggle()
            probe.findChild(QObject, "openWallpapers").clicked.emit()
            QTest.qWait(30)
            gallery = probe.findChild(QObject, "wallpaperGallery")
            self.assertIsNotNone(gallery)
            self.assertTrue(engine.evaluate("probe.appearance.browsingWallpapers").toBool())
            self.assertFalse(appearance.property("visible"))
            self.assertEqual(gallery.property("height"), 400)
            engine.globalObject().setProperty("gallery", engine.newQObject(gallery))
            self.assertIsNotNone(gallery.findChild(QObject, "wallhavenQuery"))
            self.assertIsNotNone(gallery.findChild(QObject, "wallhavenResults"))
            gallery.findChild(QObject, "backFromWallpapers").clicked.emit()
            QTest.qWait(30)
            self.assertFalse(engine.evaluate("probe.appearance.browsingWallpapers").toBool())
            self.assertTrue(appearance.property("visible"))
            self.assertTrue(probe.findChild(QObject, "paletteToggle").property("checked"))
            self.assertIsNone(probe.findChild(QObject, "wallpaperGallery"))
            probe.findChild(QObject, "openWallpapers").clicked.emit()
            QTest.qWait(30)
            self.assertTrue(engine.evaluate("probe.appearance.goBack()").toBool())
            self.assertFalse(engine.evaluate("probe.appearance.goBack()").toBool())
            probe.deleteLater()

    def test_wallpaper_loop(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb.Bar
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Launcher.WallpaperCarousel {{
    width: 1200
    height: 224
    bar: BarBase {{}}
    images: Array.from({{ length: 12 }}, (_, i) => ({{ name: "Image " + i, path: "" + i }}))
    currentIndex: 11
    property string chosenPath: ""
    property string browsedPath: ""
    onChosen: path => chosenPath = path
    onBrowsed: path => browsedPath = path
}}
""".encode(), QUrl())
            gallery = component.create()
            self.assertIsNotNone(gallery, "\n".join(error.toString() for error in component.errors()))
            engine.globalObject().setProperty("gallery", engine.newQObject(gallery))
            QTest.qWait(220)
            for step, expected in [(1, 0), (-1, 11)]:
                with self.subTest(direction=step):
                    previous = gallery.property("offset")
                    engine.evaluate(f"gallery.navigate({step})")
                    self.assertEqual(gallery.property("browsedPath"), str(expected))
                    travel = 0
                    for _ in range(8):
                        QTest.qWait(30)
                        offset = gallery.property("offset")
                        distance = abs(offset - previous)
                        travel += min(distance, 12 - distance)
                        previous = offset
                    self.assertEqual(gallery.property("currentIndex"), expected)
                    self.assertEqual(gallery.property("currentPath"), str(expected))
                    self.assertAlmostEqual(travel, 1, delta=0.05)
                    self.assertAlmostEqual(engine.evaluate(
                        "gallery.currentItem.x + gallery.currentItem.width / 2").toNumber(), 600, delta=1)
            engine.evaluate("gallery.currentItem.clicked()")
            self.assertEqual(gallery.property("chosenPath"), "11")
            for count in [0, 1, 2]:
                with self.subTest(count=count):
                    engine.evaluate(f"gallery.images = Array.from({{ length: {count} }}, (_, i) => "
                                    "({ name: 'Image ' + i, path: '' + i }))")
                    engine.evaluate("gallery.incrementCurrentIndex()")
                    QTest.qWait(220)
                    self.assertEqual(engine.evaluate("gallery.images.length").toInt(), count)
                    if count < 2:
                        self.assertEqual(gallery.property("count"), count)
                    if count:
                        self.assertTrue(0 <= gallery.property("currentIndex") < gallery.property("count"))
                        self.assertAlmostEqual(engine.evaluate(
                            "gallery.currentItem.x + gallery.currentItem.width / 2").toNumber(), 600, delta=1)
                    if count == 2:
                        distance = engine.evaluate("""Math.abs(
                            gallery.itemAtIndex(1 - gallery.currentIndex).x - gallery.currentItem.x)""").toNumber()
                        self.assertLessEqual(distance, gallery.property("tileWidth") + 9)
                        engine.evaluate("gallery.currentIndex = gallery.count - 1")
                        QTest.qWait(220)
                        self.assertEqual(gallery.property("currentPath"), "1")
                        engine.evaluate("gallery.currentItem.clicked()")
                        self.assertEqual(gallery.property("chosenPath"), "1")
            gallery.deleteLater()

    def test_wallpaper_card(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = launcher_engine(folder)
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb.Bar
import "{(YASB / 'modules/launcher').as_uri()}" as Launcher
Launcher.WallpaperResult {{
    width: 300
    height: 224
    bar: BarBase {{}}
    text: "<b>wallpaper.jpg</b>"
    property bool activated: false
    onClicked: activated = true
}}
""".encode(), QUrl())
            card = component.create()
            self.assertIsNotNone(card, "\n".join(error.toString() for error in component.errors()))
            engine.globalObject().setProperty("card", engine.newQObject(card))
            self.assertAlmostEqual(card.property("scale"), 0.86)
            card.setProperty("selected", True)
            QTest.qWait(160)
            self.assertAlmostEqual(card.property("scale"), 1)
            geometry = engine.evaluate("""(() => {
                const column = card.contentItem.children[0]
                column.forceLayout()
                const image = column.children[0]
                const caption = column.children.find(child => child.text === card.text)
                card.clicked()
                return JSON.stringify({
                    ratio: image.width / image.height,
                    captionBelow: caption.y >= image.y + image.height,
                    fits: column.height <= card.availableHeight,
                    caption: caption.text,
                    plainText: caption.textFormat === 0
                })
            })()""")
            self.assertFalse(geometry.isError(), geometry.toString())
            result = json.loads(geometry.toString())
            self.assertAlmostEqual(result["ratio"], 16 / 9)
            self.assertTrue(result["captionBelow"], result)
            self.assertTrue(result["fits"], result)
            self.assertEqual(result["caption"], "<b>wallpaper.jpg</b>")
            self.assertTrue(result["plainText"])
            self.assertTrue(card.property("activated"))
            card.deleteLater()

    def test_typography(self):
        # Resolve the real QML font files, not similarly named system fonts.
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder)
            probe = QQmlComponent(engine)
            probe.setData(b"""
import QtQuick
import "settings"
import "modules/launcher/Actions.js" as Actions
Item {
    property bool loaded: [Typography.google, Typography.rubik, Typography.caskaydia, Typography.material]
        .every(loader => loader.status === FontLoader.Ready)
    property bool actionsReady: Actions.matching("").every(action => Symbols[action.symbol]?.length === 1)
    UiText { objectName: "body"; text: "YACS" }
    UiText { objectName: "clock"; text: "12:34"; font.family: Typography.clock }
    UiText { objectName: "mono"; text: "100%"; font.family: Typography.mono }
    MaterialIcon { objectName: "icon"; text: Symbols.wifi; font.pixelSize: 24 }
}
""", QUrl.fromLocalFile(str(YASB / "TypographyProbe.qml")))
            self.assertTrue(probe.isReady(), probe.errorString())
            obj = probe.create()
            self.assertIsNotNone(obj, probe.errorString())
            self.assertTrue(obj.property("loaded"))
            self.assertTrue(obj.property("actionsReady"))
            fonts = {item.objectName(): QRawFont.fromFont(item.property("font"))
                     for item in obj.children() if item.objectName()}
            self.assertEqual(fonts["body"].familyName(), "Google Sans Flex")
            self.assertEqual(fonts["clock"].familyName(), "Rubik")
            self.assertIn(fonts["mono"].familyName(), ("CaskaydiaCove Nerd Font", "CaskaydiaCove NF"))
            self.assertEqual(fonts["icon"].familyName(), "Material Symbols Rounded")
            catalog = (YASB / "settings/Symbols.qml").read_text(encoding="utf-8")
            glyphs = re.findall(r'property string (\w+): "\\u([0-9a-f]{4})"', catalog)
            self.assertTrue(glyphs)
            for name, code in glyphs:
                self.assertTrue(fonts["icon"].supportsCharacter(int(code, 16)), name)

    def test_frame(self):
        self.assertTrue((YASB / "themes" / (FRAME["theme"] + ".qml")).is_file())
        bars = FRAME["bars"].values()
        self.assertCountEqual([b["edge"] for b in bars], ["left", "top", "right", "bottom"])
        for bar in bars:
            self.assertTrue((YASB / "layouts" / (bar["layout"] + ".qml")).is_file())
            for slot in bar["widgets"].values():
                for name in slot:
                    entry = YASB / "widgets" / name / (name + ".qml")
                    self.assertTrue(entry.is_file(), entry)

    def test_theme_reload_with_cached_palette(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            engine = settings_engine(folder)
            engine.addImportPath(str(YASB_INSTALL_DIR / "core/qml"))
            shutil.copytree(YASB / "settings", root / "settings")
            shutil.copytree(YASB / "themes", root / "themes")
            palette = root / "settings/Caelestia.qml"
            current = palette.read_text(encoding="utf-8")
            cached = re.sub(r"^    readonly property color frame:.*\n", """
    readonly property color primarySeed: "#1b60c4"
    function tone(seed: color, saturation: real, lightness: real): color {
        return Qt.hsla(seed.hslHue, Math.sqrt(seed.hslSaturation) * saturation, lightness, 1)
    }
""", current, flags=re.MULTILINE)
            cached = cached.replace("primaryContainer: activePalette.selection",
                                    "primaryContainer: tone(primarySeed, 0.44, 0.26)")
            palette.write_text(cached, encoding="utf-8")

            loader = QQmlComponent(engine)
            loader.setData(b"""
import QtQml
import "settings"
QtObject {
    readonly property bool hasFrame: Caelestia.frame !== undefined
    function usePalette(palettes: var) { Desktop.wallpaperPalette = palettes }
}
""", QUrl.fromLocalFile(str(root / "CachedPalette.qml")))
            instance = loader.create()
            self.assertIsNotNone(instance, loader.errorString())
            self.assertFalse(instance.property("hasFrame"))
            engine.globalObject().setProperty("legacy", engine.newQObject(instance))
            engine.evaluate(f"legacy.usePalette({json.dumps(WALLPAPER_PALETTES)})")
            palette.write_text(current, encoding="utf-8")

            url = QUrl.fromLocalFile(str(root / "themes" / (FRAME["theme"] + ".qml")))
            url.setQuery("revision=1")
            component = QQmlComponent(engine, url)
            theme = component.create()
            self.assertIsNotNone(theme, component.errorString())
            engine.globalObject().setProperty("theme", engine.newQObject(theme))
            result = engine.evaluate("[theme.bar.background, theme.colors.background, theme.colors.card].map(String).join(',')")
            self.assertEqual(result.toString(), "#15325b,#112849,#22334c")

    def test_hotkeys(self):
        settings = (YASB / "settings/Desktop.qml").read_text(encoding="utf-8")
        yasb_keys = dict(re.findall(r'property string (\w+Key): "([^"]+)"', settings))
        self.assertTrue(yasb_keys)
        self.assertEqual(len(yasb_keys), len(set(yasb_keys.values())), "Duplicate YASB shortcut")

        glazewm_keys = [key for row in GLAZE["keybindings"] for key in row["bindings"]]
        self.assertEqual(len(glazewm_keys), len(set(glazewm_keys)), "Duplicate GlazeWM shortcut")

        self.assertFalse(set(yasb_keys.values()).intersection(glazewm_keys), "Duplicate global shortcut")

        catalog = (YASB / "modules/shortcuts/ShortcutCatalog.js").read_text(encoding="utf-8")
        entries = json.loads(catalog.split("var entries = ", 1)[1].strip().removesuffix(";"))
        self.assertEqual(set(yasb_keys.values()), {
            key for entry in entries if entry["source"] == "YASB" and entry["mode"] == "global"
            for key in entry["keys"]
        }, "YASB shortcut reference is out of date")
        expected = [
            (row["bindings"], row["commands"], "resize")
            for mode in GLAZE["binding_modes"] if mode["name"] == "resize"
            for row in mode["keybindings"]
        ] + [(row["bindings"], row["commands"], "global") for row in GLAZE["keybindings"]]
        actual = [(entry["keys"], entry["commands"], entry["mode"])
                  for entry in entries if entry["source"] == "GlazeWM"]
        self.assertEqual(expected, actual, "GlazeWM shortcut reference is out of date")
        self.assertTrue(all(entry["description"] for entry in entries))

    def test_palette(self):
        palette = YASB / "settings/Caelestia.qml"
        effects = GLAZE["window_effects"]
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder)
            shutil.copytree(YASB / "settings", Path(folder) / "settings")
            component = QQmlComponent(engine)
            component.setData(b"""
import QtQuick
import "settings"
QtObject {
    readonly property string focusedBorder: Caelestia.rose.toString()
    readonly property string unfocusedBorder: Caelestia.divider.toString()
}
""", QUrl.fromLocalFile(str(Path(folder) / "PaletteTest.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, component.errorString())
            self.assertEqual(probe.property("focusedBorder"), effects["focused_window"]["border"]["color"])
            self.assertEqual(probe.property("unfocusedBorder"), effects["other_windows"]["border"]["color"])
        for path in YASB.rglob("*.qml"):
            if path != palette:
                self.assertNotRegex(path.read_text(encoding="utf-8"), r'"#[0-9a-fA-F]{3,8}"', str(path))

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
        self.assertEqual(len(actions), len({a["id"] for a in actions}))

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
                "sidebar": ["clock24", "notifications", "keyboard", "volume", "microphone",
                            "network", "bluetooth", "battery", "powerPlans"],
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
