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

ROOT = Path(__file__).resolve().parents[2]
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
    launcher = Path(folder) / "modules/launcher"
    launcher.mkdir(parents=True)
    shutil.copy(YASB / "modules/launcher/Actions.js", launcher)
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
