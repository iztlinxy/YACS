"""Desktop regression tests for wallpaper."""

import unittest

from desktop_support import (
    json,
    shutil,
    tempfile,
    Path,
    QObject,
    Property,
    QUrl,
    Signal,
    QQmlComponent,
    QTest,
    YASB,
    YASB_INSTALL_DIR,
    FRAME,
    WALLPAPER_PALETTES,
    settings_engine,
    launcher_engine,
    copy_service,
)


class WallpaperTests(unittest.TestCase):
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
    function resolve(path) {
        if (path.startsWith("file:///")) return decodeURIComponent(path.slice(8))
        if (path.startsWith("file://")) return "//" + decodeURIComponent(path.slice(7))
        return path
    }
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
    readonly property var downloads: Wallhaven
    readonly property string saved: FileStore.data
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
    }
}
""", QUrl.fromLocalFile(str(Path(folder) / "PaletteProbe.qml")))
            probe = component.create()
            self.assertIsNotNone(probe, "\n".join(error.toString() for error in component.errors()))
            engine.globalObject().setProperty("probe", engine.newQObject(probe))
            engine.globalObject().setProperty("wallpaperPalettes", engine.evaluate(f"({json.dumps(WALLPAPER_PALETTES)})"))
            for name in ("darkTheme", "darkPalette", "lightPalette", "paletteToggle", "schemeChoices"):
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
                catalog.paletteReader.output = JSON.stringify({
                    dark: wallpaperPalettes.dark, light: wallpaperPalettes.light,
                    analysis: { seed: "#15325b", dark: true, flavour: "content" }
                }) + "\\r\\n"
                catalog.paletteReader.complete(0)
                const schemes = catalog.readyPalette.value.schemes
                result.precomputed = Object.keys(schemes).join(",") === "default,contrast,soft"
                    && Object.keys(schemes)
                    .every(id => schemes[id].dark.accent && schemes[id].light.accent)
                result.waitsForWallpaper = probe.palette === null && catalog.wallpaperSettle.running
                catalog.wallpaperSettle.stop()
                catalog.publishPalette()
                result.reusesPalettes = probe.darkPalette === schemes.default.dark
                    && probe.lightPalette === schemes.default.light
                    && probe.palette.analysis?.seed === "#15325b"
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
                result.incompleteKeepsDark = probe.primary.toString() === wallpaperPalettes.dark.accent
                darkTheme.clicked()
                result.incompleteKeepsLight = probe.primary.toString() === wallpaperPalettes.light.accent
                    && probe.frame.toString() === wallpaperPalettes.light.frame
                const previews = new Set()
                for (let i = 0; i < schemeChoices.count; ++i) {
                    const choice = schemeChoices.itemAt(i)
                    choice.clicked()
                    if (!choice.checked || choice.tones.accent.toString() !== probe.primary.toString()) break
                    previews.add(probe.frame.toString() + probe.primary.toString())
                }
                result.previews = previews.size
                result.savedStyle = JSON.parse(probe.saved).schemeId === "soft" && !catalog.paletteReader.running
                result.softLight = !darkTheme.selected && probe.lightPalette === schemes.soft.light
                darkTheme.clicked()
                result.softDark = darkTheme.selected && probe.darkPalette === schemes.soft.dark
                darkTheme.clicked()
                schemeChoices.itemAt(0).clicked()
                result.reset = probe.primary.toString() === wallpaperPalettes.light.accent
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
                result.supersededPalette = probe.palette.dark.accent.toString() === wallpaperPalettes.dark.accent
                    && catalog.wallpaperSettle.running
                catalog.wallpaperSettle.stop()
                catalog.publishPalette()
                result.finalPalette = probe.palette.dark.accent.toString() === "#00ff00"
                    && !catalog.paletteJob && !catalog.paletteRequest && !catalog.readyPalette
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
                "precomputed": True, "reusesPalettes": True, "waitsForWallpaper": True,
                "palettesCollapsed": True, "bothPalettes": True,
                "palettesHiddenAgain": True, "lightTheme": True,
                "lightIgnoresLegacyAccents": True, "darkIgnoresLegacyAccents": True, "frameAdapts": True,
                "tonalRoles": "#15325b,#172437,#2f435f,#374f71,#344968,#a0c6ff",
                "secondaryStaysWithinFamily": True,
                "incompleteKeepsDark": True, "incompleteKeepsLight": True,
                "previews": 3, "softDark": True, "softLight": True, "savedStyle": True, "reset": True,
                "supersededPalette": True, "finalPalette": True,
                "currentInLibrary": True, "currentOutsideLibrary": True, "noCurrent": True,
            })
            QTest.qWait(550)
            self.assertTrue(engine.evaluate('probe.palette?.dark.accent.toString() === "#00ff00"').toBool())
            self.assertIsNone(probe.findChild(QObject, "wallpaperGallery"))
            appearance = probe.findChild(QObject, "wallpaperAppearance")
            self.assertTrue(appearance.property("visible"))
            folders = probe.findChild(QObject, "wallpaperFolders")
            picker = probe.findChild(QObject, "wallpaperFolderPicker")
            self.assertIsNotNone(picker)
            engine.globalObject().setProperty("folders", engine.newQObject(folders))
            self.assertFalse(folders.property("dialogVisible"))
            self.assertIsNotNone(probe.findChild(QObject, "browselibraryFolder"))
            self.assertIsNotNone(probe.findChild(QObject, "browsedownloadsFolder"))
            self.assertEqual(engine.evaluate("probe.catalog.folders.length").toInt(), 1)
            library_path = Path(folder) / "Wall papers" / "niÃ±o #1"
            downloads_path = Path(folder) / "Wallhaven downloads"
            library_path.mkdir(parents=True)
            downloads_path.mkdir()
            library = library_path.as_posix()
            downloads = downloads_path.as_posix()
            def select_folder(path):
                # Exercise the native dialog's acceptance callback without opening a system window.
                result = engine.evaluate(f'folders.selectFolder({json.dumps(QUrl.fromLocalFile(str(path)).toString())})')
                self.assertFalse(result.isError(), result.toString())

            select_folder(library_path)
            folders.setProperty("selectedKind", "downloads")
            select_folder(downloads_path)
            self.assertEqual(engine.evaluate("JSON.stringify(probe.catalog.folders)").toString(),
                             json.dumps([library, downloads], ensure_ascii=False, separators=(",", ":")),
                             folders.property("message"))
            self.assertEqual(engine.evaluate("probe.downloads.downloadFolder").toString(), downloads)
            saved_folders = json.loads(probe.property("saved"))
            self.assertEqual(saved_folders["wallpaperFolder"], library)
            self.assertEqual(saved_folders["wallhavenDownloadFolder"], downloads)
            self.assertEqual(probe.findChild(QObject, "libraryFolderPath").property("text"),
                             library)
            self.assertEqual(probe.findChild(QObject, "downloadsFolderPath").property("text"),
                             downloads)
            picker.rejected.emit()
            self.assertEqual(json.loads(probe.property("saved")), saved_folders)
            engine.evaluate('probe.downloads.download({ id: "abc123" }, false)')
            command = engine.evaluate("probe.downloads.downloadJob.command").toVariant()
            self.assertEqual(command[command.index("-Destination") + 1], downloads)
            engine.evaluate('folders.saveFolder("library", "relative/folder")')
            self.assertTrue(folders.property("invalid"))
            self.assertEqual(engine.evaluate("probe.catalog.folders[0]").toString(), library)
            folders.setProperty("selectedKind", "library")
            select_folder(downloads.upper() + "/")
            self.assertEqual(engine.evaluate("probe.catalog.folders.length").toInt(), 1)
            probe.findChild(QObject, "resetlibraryFolder").clicked.emit()
            self.assertEqual(engine.evaluate("probe.downloads.downloadFolder").toString(), downloads)
            probe.findChild(QObject, "resetdownloadsFolder").clicked.emit()
            self.assertEqual(engine.evaluate("probe.catalog.folders.length").toInt(), 1)
            self.assertEqual(engine.evaluate("probe.downloads.downloadFolder").toString(),
                             "%USERPROFILE%/Pictures/Wallhaven")
            self.assertNotIn("wallpaperFolder", json.loads(probe.property("saved")))
            self.assertNotIn("wallhavenDownloadFolder", json.loads(probe.property("saved")))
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


if __name__ == "__main__":
    unittest.main()
