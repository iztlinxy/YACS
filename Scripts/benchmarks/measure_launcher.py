"""Measure Apps.js in Qt without reading the installed application catalog."""

import hashlib
import json
import platform
from datetime import datetime, timezone
from math import ceil
from pathlib import Path
from statistics import median
from time import perf_counter_ns

from PySide6.QtCore import QCoreApplication, qVersion
from PySide6.QtQml import QJSEngine


def measure(engine, search, size, query):
    apps = [{"id": str(i), "name": f"Editor de imágenes {i:04d}"} for i in range(size)]
    apps[-1]["name"] = "Firefox"
    args = [apps, [], [], {}, {}, query, True, 40]
    values = [engine.evaluate("(" + json.dumps(item) + ")") for item in args]
    build = engine.evaluate("catalog")
    build_samples = []
    if build.isCallable():
        for i in range(35):
            start = perf_counter_ns()
            index = build.call(values[:5])
            elapsed = (perf_counter_ns() - start) / 1e6
            if index.isError():
                raise RuntimeError(index.toString())
            if i >= 5:
                build_samples.append(round(elapsed, 4))
        values = [index, *values[5:]]
    samples = []
    for i in range(35):
        start = perf_counter_ns()
        result = search.call(values)
        elapsed = (perf_counter_ns() - start) / 1e6
        if result.isError() or not result.isArray():
            raise RuntimeError(result.toString())
        expected = {"": size, "editor": 40, "fireofx": 1}[query]
        if result.property("length").toInt() != expected:
            raise ValueError(f"Unexpected result count for {query!r}")
        if i >= 5:
            samples.append(round(elapsed, 4))
    return dict(size=size, query=query, samplesMs=samples, buildSamplesMs=build_samples,
                buildMedianMs=median(build_samples) if build_samples else None, medianMs=median(samples),
                p95Ms=sorted(samples)[ceil(0.95 * len(samples)) - 1])


if __name__ == "__main__":
    app = QCoreApplication([])
    engine = QJSEngine()
    source = Path(__file__).resolve().parents[2] / "yasb/modules/launcher/Apps.js"
    code = source.read_bytes()
    search = engine.evaluate(code.decode("utf-8-sig") + "\nresults")
    if not search.isCallable():
        raise RuntimeError(search.toString())
    print(json.dumps(dict(
        measuredAtUtc=datetime.now(timezone.utc).isoformat(),
        sourceSha256=hashlib.sha256(code).hexdigest(),
        qt=qVersion(), python=platform.python_version(), os=platform.platform(),
        scope="Qt JS calls, synthetic apps, 5 warm-ups per case. Catalog preparation timed separately when available. No UI or provider I/O.",
        cases=[measure(engine, search, size, query)
               for size in (250, 1000) for query in ("", "editor", "fireofx")],
    ), indent=2))
