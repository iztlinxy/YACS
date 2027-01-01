"""Compare a trusted earlier checkout's launcher with the working tree in Qt."""
import argparse
import json
import random
from itertools import product
from pathlib import Path

from PySide6.QtCore import QCoreApplication
from PySide6.QtQml import QJSEngine


def scenarios():
    rng = random.Random(101)
    names = ["Calculadora", "Notepad", "Editor de imágenes", "Visual Studio",
             "Browser", "Cámara", "Abrir un archivo"]
    apps = [{"id": str(i), "name": f"{rng.choice(names)} {i}"} for i in range(100)]
    preferences = [apps, ["4", "11", "3", "3", "101"], ["4", "46", "30"],
                   {"1": "foto", "2": "abc"}, {str(i): rng.randrange(8) for i in range(100)}]
    queries = ["", "e", "ed", "editor", "editro", "archivo", "arc", "stu", "vs", "2",
               "abc", "imagen", "cal", "camara", "foto", "browser", "19", "aplicacion", "zx"]
    queries.extend("".join(rng.choices("abcdetsonv1234", k=rng.randrange(1, 8))) for _ in range(100))
    return preferences, list(product((True, False), (1, 10, 40), queries))


def run(root, preferences, cases):
    engine = QJSEngine()
    code = (root / "yasb/modules/launcher/Apps.js").read_text(encoding="utf-8-sig")
    search = engine.evaluate(code + "\nresults")
    build = engine.evaluate("catalog")
    args = [engine.evaluate("(" + json.dumps(value) + ")") for value in preferences]
    if build.isCallable():
        args = [build.call(args)]
    for fuzzy, limit, query in cases:
        result = search.call(args + [engine.toScriptValue(arg) for arg in (query, fuzzy, limit)])
        if result.isError() or not result.isArray():
            raise RuntimeError(result.toString())
        yield result.toVariant()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    app = QCoreApplication([])
    prefs, cases = scenarios()
    before = run(parser.parse_args().before, prefs, cases)
    after = run(Path(__file__).resolve().parents[2], prefs, cases)
    for case, previous, current in zip(cases, before, after, strict=True):
        if previous != current:
            raise AssertionError(f"Different results for fuzzy, limit, query = {case!r}")
    print(f"Matched {len(cases)} launcher cases.")
