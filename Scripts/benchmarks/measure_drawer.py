"""Measure actual Qt Quick swaps for the project drawer on each connected display."""
import argparse
import json
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path
from time import perf_counter_ns

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tests/desktop"))
from desktop_support import APP, QQmlComponent, QTest, Qt, QUrl, YASB, settings_engine
from PySide6.QtCore import QEventLoop, QTimer


def measure(screen, cycles):
    with tempfile.TemporaryDirectory() as folder:
        engine = settings_engine(folder, "{}")
        component = QQmlComponent(engine)
        component.setData(f"""
import QtQuick
import "{(YASB/'components').as_uri()}" as Panels
Window {{
    id: win
    title: "YACS drawer benchmark"
    width: 380; height: 200; color: "#151821"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput
    property real revealProgress: 0
    property bool bottom: false
    Panels.PanelTransition {{ id: opening; target: win; entering: true }}
    Panels.PanelTransition {{ id: closing; target: win; entering: false }}
    function expand() {{ closing.stop(); opening.restart() }}
    function collapse() {{ opening.stop(); closing.restart() }}
    Panels.EdgeDrawer {{
        anchors.fill: parent
        fromBottom: win.bottom
        progress: win.revealProgress; curve: 24; ink: "#32394b"
        Text {{
            anchors.centerIn: parent; color: "white"; font.pixelSize: 18
            text: "YACS · " + (win.bottom ? "Launcher" : "Dashboard") + " · Frame test"
        }}
    }}
}}
""".encode(), QUrl())
        window = component.create()
        if not window:
            raise RuntimeError(component.errorString())
        frames = []

        def swap():
            frames.append(perf_counter_ns())

        def transition(opening, reverse=False):
            # Let the native event loop drive animations. Polling with qWait
            # can quantize observations to the Windows timer resolution.
            loop = QEventLoop()
            reversed_at = None

            def interrupt():
                nonlocal reversed_at
                reversed_at = window.property("revealProgress")
                window.collapse()

            start = perf_counter_ns()
            (window.expand if opening else window.collapse)()
            if reverse:
                QTimer.singleShot(80, interrupt)
            QTimer.singleShot(420, loop.quit)
            loop.exec()
            if reverse and not (reversed_at is not None and 0 < reversed_at < 1):
                raise RuntimeError("Reversal missed the animation")
            if window.property("revealProgress") != int(opening and not reverse):
                raise RuntimeError("Drawer failed to reach the requested endpoint")
            samples = [round((t - start) / 1e6, 3) for t in frames if t >= start]
            if len(samples) < 2:
                raise RuntimeError("Insufficient presented frames")
            return samples

        try:
            window.setScreen(screen)
            geometry = screen.availableGeometry()
            window.setPosition(geometry.center().x() - 190, geometry.center().y() - 100)
            # Never wait for Python from the renderer while Qt holds the GUI thread.
            window.frameSwapped.connect(swap, Qt.QueuedConnection)
            window.show()
            QTest.qWait(400)
            if not window.isExposed() or window.screen() != screen:
                raise RuntimeError("Probe is not exposed on the requested screen")
            transition(True)
            transition(False)
            runs = []
            for i in range(cycles):
                window.setProperty("bottom", bool(i % 2))
                QTest.qWait(40)
                runs.append(dict(enter=transition(True), exit=transition(False),
                                 reversal=transition(True, True)))
            return dict(scale=window.devicePixelRatio(), refreshHz=screen.refreshRate(),
                        backend=window.rendererInterface().graphicsApi().name, runs=runs)
        finally:
            window.close()
            window.deleteLater()
            QTest.qWait(20)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cycles", type=int, choices=range(1, 51), default=10)
    args = parser.parse_args()
    if APP.platformName() in ("offscreen", "minimal"):
        parser.error("Run on a visible desktop")
    print(json.dumps(dict(startUtc=datetime.now(timezone.utc).isoformat(),
                          scope="Milliseconds to queued frameSwapped delivery. Synthetic content, one warm-up.",
                          displays=[measure(screen, args.cycles) for screen in APP.screens()])))
