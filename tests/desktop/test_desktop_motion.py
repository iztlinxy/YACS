import tempfile
import unittest

from desktop_support import QQmlComponent, QTest, QUrl, YASB, settings_engine


class MotionTests(unittest.TestCase):
    def test_reversal_and_reduced_motion(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import "{(YASB / 'components').as_uri()}" as Panels
import "{(YASB / 'settings').as_uri()}" as Settings
Item {{
    id: panel
    property real revealProgress: 0
    Panels.PanelTransition {{ id: opening; target: panel; entering: true }}
    Panels.PanelTransition {{ id: closing; target: panel; entering: false }}
    function showPanel() {{ closing.stop(); opening.restart() }}
    function hidePanel() {{ opening.stop(); closing.restart() }}
    function reduce() {{ Settings.Desktop.toggle("reduceMotion") }}
}}
""".encode(), QUrl())
            panel = component.create()
            self.assertIsNotNone(panel, component.errorString())

            def progress():
                return panel.property("revealProgress")

            panel.showPanel()
            QTest.qWait(90)
            partial = progress()
            self.assertTrue(0 < partial < 1)
            panel.hidePanel()
            self.assertAlmostEqual(progress(), partial)
            QTest.qWait(80)
            partial_exit = progress()
            self.assertTrue(0 < partial_exit < partial)
            panel.showPanel()
            self.assertAlmostEqual(progress(), partial_exit)
            QTest.qWait(320)
            self.assertEqual(progress(), 1)
            panel.reduce()
            panel.hidePanel()
            self.assertEqual(progress(), 0)
            panel.showPanel()
            self.assertEqual(progress(), 1)

    def test_drawer_edges_and_clipping(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import "{(YASB/'components').as_uri()}" as C
Window {{
    width: 360; height: 300; visible: true; flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus; color: "#dad6c0"
    property real progress: 1
    id: win
    C.EdgeDrawer {{
        width: 340; height: 130; x:10; curve:24; ink:"#242833"; progress: win.progress
        Rectangle {{anchors.centerIn: parent; width:250; height:94; color:"#59748a";radius:24}}
    }}
    C.EdgeDrawer {{
        width: 340; height: 130; x:10; y:170; curve:24; ink:"#242833"; fromBottom:true; progress: win.progress
        Rectangle {{anchors.centerIn: parent; width:250; height:94; color:"#59748a";radius:24}}
    }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            try:
                for progress in (1.0, 0.5, 0.0):
                    window.setProperty("progress", progress)
                    QTest.qWait(80)
                    image = window.grabWindow()
                    # The offscreen backend may return physical pixels with DPR 1.
                    scale = image.width() / window.width()

                    def pixel(x, y):
                        return image.pixelColor(round(x * scale), round(y * scale)).name()

                    for y in (2, 25, 60, 85, 125, 140):
                        for x in (16, 31, 40, 180):
                            px, py = round(x * scale), round(y * scale)
                            self.assertEqual(image.pixel(px, py), image.pixel(px, image.height() - 1 - py))
                            self.assertEqual(image.pixel(px, py), image.pixel(image.width() - 1 - px, py))
                    self.assertEqual(pixel(180, 85), "#59748a" if progress == 1 else "#dad6c0")
                    self.assertEqual(pixel(31, 2), "#242833" if progress else "#dad6c0")
                    self.assertEqual(pixel(31, 25), "#dad6c0")
            finally:
                window.close()
                window.deleteLater()
