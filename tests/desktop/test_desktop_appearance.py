"""Desktop regression tests for appearance."""

import unittest

from desktop_support import (
    json,
    re,
    shutil,
    tempfile,
    Path,
    Property,
    Qt,
    QUrl,
    QRawFont,
    QObject,
    QTest,
    QQmlComponent,
    ROOT,
    YASB,
    YASB_INSTALL_DIR,
    FRAME,
    GLAZE,
    WALLPAPER_PALETTES,
    settings_engine,
)


class AppearanceTests(unittest.TestCase):
    def test_wallpaper_changes_with_open_scheme_picker(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, '{"darkTheme":true}')
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import "settings"
import "modules/settings" as Settings
Item {{
    width: 520
    Settings.ColourSchemePicker {{ width: parent.width }}
    function cycle() {{
        const sample = {json.dumps(WALLPAPER_PALETTES)}
        for (const style of Caelestia.styles) {{
            Caelestia.selectScheme(style.id)
            Desktop.wallpaperPalette = null
            Desktop.wallpaperPalette = sample
            Caelestia.toggleMode()
            if (!Caelestia.primary.valid || Caelestia.scheme !== style.id) return false
        }}
        return true
    }}
}}
""".encode(), QUrl.fromLocalFile(str(YASB / "SchemeCycle.qml")))
            obj = component.create()
            self.assertIsNotNone(obj, component.errorString())
            for _ in range(3):
                self.assertTrue(obj.cycle())

    def test_migrate_gray_wallpaper(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, '{"schemeId":"dynamic/monochrome","smartMode":true}')
            component = QQmlComponent(engine)
            component.setData(b"""
import QtQuick
import "settings"
QtObject {
    function check() {
        if (Caelestia.scheme !== "default" || Caelestia.findSchemes("mono").length) return false
        const gray = Object.assign({}, Caelestia.baseDark)
        for (const key of Object.keys(gray)) gray[key] = "#888888"
        Desktop.wallpaperPalette = {dark: gray, light: gray, analysis: {dark: false}}
        if (Caelestia.darkTheme || Caelestia.findSchemes("").length !== 3) return false
        for (const style of Caelestia.findSchemes("")) {
            Caelestia.selectScheme(style.id)
            if (Caelestia.primary.hslSaturation < 0.01) return false
        }
        Caelestia.toggleMode()
        return Caelestia.darkTheme && !Caelestia.automaticMode
    }
}
""", QUrl.fromLocalFile(str(YASB / "GrayTest.qml")))
            obj = component.create()
            self.assertIsNotNone(obj, component.errorString())
            self.assertTrue(obj.check())

    def test_colour_schemes(self):
        def luminance(hex_code):
            values = [int(hex_code[i:i+2], 16) / 255 for i in (1, 3, 5)]
            channels = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in values]
            return sum(a * b for a, b in zip(channels, (0.2126, 0.7152, 0.0722)))

        def contrast(a, b):
            low, high = sorted((luminance(a), luminance(b)))
            return (high + 0.05) / (low + 0.05)

        for initial in ("default", "contrast", "expressive", "vibrant", "neutral", "soft", "caelestia", "monochrome", "unknown"):
            expected = {"contrast": "contrast", "soft": "soft", "expressive": "contrast",
                        "vibrant": "soft"}.get(initial, "default")
            with tempfile.TemporaryDirectory() as folder:
                engine = settings_engine(folder, json.dumps({"colourScheme": initial, "darkTheme": False}))
                component = QQmlComponent(engine)
                component.setData(f"""
import QtQuick
import "{(YASB / 'settings').as_uri()}"
QtObject {{
    readonly property string selected: Caelestia.scheme
    readonly property bool dark: Caelestia.darkTheme
    function loadSample() {{ Desktop.wallpaperPalette = {json.dumps(WALLPAPER_PALETTES)} }}
    function snapshot() {{
        const result = {{}}
        for (const style of Caelestia.styles) {{
            const pair = result[style.id] = {{}}
            for (const mode of ["dark", "light"]) {{
                const tones = Caelestia.paletteFor(style.id, mode === "dark")
                const colors = pair[mode] = {{}}
                for (const key of Object.keys(tones)) colors[key] = tones[key].toString()
            }}
        }}
        return JSON.stringify(result)
    }}
}}
""".encode(), QUrl())
                probe = component.create()
                self.assertIsNotNone(probe, component.errorString())
                for sample in (False, True):
                    if sample:
                        probe.loadSample()
                    self.assertEqual(probe.property("selected"), expected)
                    self.assertFalse(probe.property("dark"))
                    styles = json.loads(probe.snapshot())
                    if sample:
                        self.assertEqual(styles["default"], WALLPAPER_PALETTES)
                    for style, pair in styles.items():
                        if style == "default":
                            continue
                        for mode, colors in pair.items():
                            with self.subTest(style=style, mode=mode, sample=sample):
                                accent = colors["accent"]
                                self.assertGreater(len({accent[1:3], accent[3:5], accent[5:]}), 1)
                                for background in ("frame", "surface", "card", "selection", "hover", "pressed"):
                                    for role in ("text", "muted", "accent", "secondary", "outline"):
                                        self.assertGreaterEqual(contrast(colors[role], colors[background]),
                                                                3 if role == "outline" else 7 if style == "contrast" else 4.5)
                                self.assertGreaterEqual(contrast(colors["ink"], colors["accent"]), 4.5)

    def test_font_settings_popup_and_persistence(self):
        with tempfile.TemporaryDirectory() as folder:
            engine = settings_engine(folder, "{}")
            component = QQmlComponent(engine)
            component.setData(f"""
import QtQuick
import Yasb
import "{(YASB / 'modules/settings').as_uri()}" as Settings
Window {{
    width: 520; height: 480; visible: true
    Settings.FontSettings {{ id: fonts; width: parent.width }}
    property bool dialogVisible: fonts.dialogVisible
    property string saved: FileStore.data
    function findPicker(item = fonts) {{
        if (item.objectName === "fontInterface") return item
        for (const child of item.children || []) {{
            const found = findPicker(child)
            if (found) return found
        }}
        return null
    }}
}}
""".encode(), QUrl())
            window = component.create()
            self.assertIsNotNone(window, component.errorString())
            window.findChild(QObject, "fontToggle").setProperty("checked", True)
            engine.globalObject().setProperty("probe", engine.newQObject(window))
            picker = engine.evaluate("probe.findPicker()").toQObject()
            self.assertIsNotNone(picker)
            self.assertGreater(picker.property("count"), 1)
            engine.evaluate("probe.findPicker().popup.open()")
            QTest.qWait(30)
            self.assertTrue(window.property("dialogVisible"))
            index = 1 if picker.property("currentIndex") == 0 else 0
            family = engine.evaluate(f"probe.findPicker().model[{index}]").toString()
            picker.activated.emit(index)
            self.assertEqual(json.loads(window.property("saved"))["fontInterface"], family)
            engine.evaluate("probe.findPicker().popup.close()")
            QTest.qWait(150)
            self.assertFalse(window.property("dialogVisible"))
            window.close()
            window.deleteLater()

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
            self.assertLess((YASB / "fonts/MaterialSymbolsRounded.ttf").stat().st_size, 512 * 1024)
            axes = bytes(fonts["icon"].fontTable("fvar"))
            for tag in (b"FILL", b"GRAD", b"opsz", b"wght"):
                self.assertIn(tag, axes)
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
            self.assertLessEqual(set(bar["widgets"]), {"left", "center", "right"})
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


if __name__ == "__main__":
    unittest.main()
