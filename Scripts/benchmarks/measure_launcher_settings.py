"""Time the actual launcher settings page with deterministic, local Qt providers."""
import argparse
import json
import os
import sys
import tempfile
from datetime import datetime, timezone
from math import ceil
from pathlib import Path
from statistics import median
from time import perf_counter_ns

ROOT = Path(__file__).resolve().parents[2]
os.environ["QT_QPA_PLATFORM"] = "offscreen"
sys.path.insert(0, str(ROOT / "tests/desktop"))
from desktop_support import QObject, QQmlComponent, QTest, QUrl, launcher_engine
from shiboken6 import isValid


def summarize(values):
    return dict(samplesMs=values, medianMs=median(values), p95Ms=sorted(values)[ceil(.95 * len(values)) - 1])


def measure(folder, source, iterations=30):
    engine = launcher_engine(folder)
    module = Path(folder) / "Yasb"
    with (module / "qmldir").open("a") as file:
        file.write("LaunchpadApps 1.0 LaunchpadApps.qml\n")
    (module / "LaunchpadApps.qml").write_text("""import QtQml
QtObject {
    property bool loading: false
    property var apps: syntheticApps
}
""")
    items = [{"id": str(i), "name": f"Editor de imágenes {i:04d}"} for i in range(999)]
    items.append({"id": "999", "name": "Firefox"})
    engine.rootContext().setContextProperty("syntheticApps", items)
    component = QQmlComponent(engine)
    component.setData(f"""
import QtQuick
import "{(source / 'yasb/modules/settings').as_uri()}" as Settings
Settings.LauncherPage {{
    width: 540
    readonly property int resultCount: matches.length
}}
""".encode(), QUrl())
    if not component.isReady():
        raise RuntimeError(component.errorString())
    timings = {"create": [], "broad": [], "narrow": [], "clear": []}
    for i in range(iterations + 5):
        start = perf_counter_ns()
        page = component.create()
        elapsed = (perf_counter_ns() - start) / 1e6
        if not page or page.property("resultCount") != 1000:
            raise RuntimeError(component.errorString() or "Catalog was not ready")
        if i >= 5:
            timings["create"].append(round(elapsed, 4))
        field = page.findChild(QObject, "appFilter")
        for key, query, expected in (("broad", "editor", 999), ("narrow", "fire", 1), ("clear", "", 1000)):
            start = perf_counter_ns()
            field.setProperty("text", query)
            count = page.property("resultCount")
            elapsed = (perf_counter_ns() - start) / 1e6
            if count != expected:
                raise ValueError((key, count, expected))
            if i >= 5:
                timings[key].append(round(elapsed, 4))
        page.deleteLater()
        QTest.qWait(5)
        if isValid(page) or isValid(field):
            raise RuntimeError(f"Page or filter survived deferred deletion in cycle {i + 1}")
    return {key: summarize(values) for key, values in timings.items()}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT, help="Checkout containing the yasb directory")
    parser.add_argument("--iterations", type=int, default=30, help="Measured page lifecycles after warm-up")
    args = parser.parse_args()
    if args.iterations < 1:
        parser.error("--iterations must be positive")
    with tempfile.TemporaryDirectory() as folder:
        print(json.dumps(dict(
            measuredAtUtc=datetime.now(timezone.utc).isoformat(),
            scope="Offscreen Qt, 1000 synthetic apps, 5 warm-ups. Synchronous component creation and filter changes only. Excludes compilation, rendering and provider I/O.",
            cases=measure(folder, args.root.resolve(), args.iterations),
            verifiedDestructions=args.iterations + 5,
        ), indent=2))
