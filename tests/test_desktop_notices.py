"""Desktop regression tests for notices."""

import unittest

from desktop_support import (
    tempfile,
    Path,
    QObject,
    Property,
    Qt,
    QUrl,
    QQmlComponent,
    QTest,
    notice_engine,
    YASB,
    settings_engine,
    copy_service,
)


class NoticeTests(unittest.TestCase):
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


if __name__ == "__main__":
    unittest.main()
