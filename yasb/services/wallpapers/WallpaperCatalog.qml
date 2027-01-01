pragma Singleton

import QtQuick
import Yasb
import "../../settings"
import "../../settings/ColourSchemes.js" as Schemes

WallpaperLibrary {
    id: root
    folders: {
        const configured = Desktop.wallpaperFolder || Environment.value("YASB_WALLPAPERS_PATH").trim()
        const path = configured ? FileStore.resolve(configured) : ""
        const downloads = FileStore.resolve(Desktop.wallhavenDownloadFolder)
        const key = value => value.replace(/\\/g, "/").replace(/\/+$/, "").toLowerCase()
        return path && key(path) !== key(downloads)
            ? [path, downloads] : [downloads]
    }
    transition: ""
    transitionDuration: 0

    property var paletteRequest: null
    property var paletteJob: null
    property var readyPalette: null

    readonly property Process paletteReader: Process {
        timeout: 45000
        onFinished: code => root.finishPalette(code)
        onFailed: message => {
            console.warn("Wallpaper palette: " + message)
            root.finishPalette(1)
        }
    }

    readonly property Timer paletteDelay: Timer {
        interval: 150
        onTriggered: root.readPalette()
    }

    // Windows can repaint the desktop after WallpaperLibrary reports success.
    readonly property Timer wallpaperSettle: Timer {
        interval: 450
        onTriggered: root.publishPalette()
    }

    Component.onCompleted: requestPalette("")
    onCurrentChanged: requestPalette("")
    onWallpaperSet: path => {
        wallpaperSettle.restart()
        requestPalette(path)
    }

    function applyWallpaper(path: string): bool {
        if (!path || !FileStore.exists(path)) return false
        return setWallpaper(FileStore.resolve(path))
    }

    function requestPalette(path: string) {
        // An explicit selection can point outside the wallpaper library.
        if (!path && (paletteRequest?.path || paletteJob?.path)) return
        readyPalette = null
        paletteRequest = { path: path }
        paletteDelay.restart()
    }

    function readPalette() {
        if (paletteJob || !paletteRequest) return
        paletteJob = paletteRequest
        paletteRequest = null
        const path = paletteJob.path
        const reader = FileStore.resolve(Qt.resolvedUrl("Read-WallpaperPalette.exe").toString())
        paletteReader.command = path ? [reader, path] : [reader]
        paletteReader.run()
    }

    function finishPalette(code: int) {
        if (!paletteJob) return
        paletteJob = null
        if (paletteRequest) {
            paletteDelay.restart()
            return
        }
        readyPalette = { value: code === 0 ? parsePalettes(String(paletteReader.output || "")) : null }
        publishPalette()
    }

    function parsePalettes(output: string): var {
        let data
        try { data = JSON.parse(output) } catch (error) { return null }
        const roles = ["frame", "surface", "lowest", "low", "card", "control", "hover", "selection",
            "pressed", "accent", "secondary", "text", "muted", "ink", "outline", "divider"]
        const palettes = { dark: {}, light: {} }
        for (const mode of ["dark", "light"]) {
            for (const role of roles) {
                const value = data?.[mode]?.[role]
                if (typeof value !== "string" || !/^#[\da-f]{6}$/i.test(value)) return null
                palettes[mode][role] = Qt.color(value)
            }
        }
        const analysis = data.analysis
        if (analysis && /^#[\da-f]{6}$/i.test(analysis.seed) && typeof analysis.dark === "boolean"
            && ["neutral", "content", "tonalspot"].includes(analysis.flavour))
            palettes.analysis = analysis
        palettes.schemes = Schemes.build(palettes.dark, palettes.light)
        // Preserve neutral accents from the full-image palette in Default.
        if (data.extracted === true)
            palettes.schemes.default = { dark: palettes.dark, light: palettes.light }
        return palettes
    }

    function publishPalette() {
        if (wallpaperSettle.running || !readyPalette) return
        if (readyPalette.value) Desktop.wallpaperPalette = readyPalette.value
        readyPalette = null
    }

    function currentPathForScreen(screenName: string): string {
        const current = images[currentIndex(screenName)]?.path
        const cached = "%APPDATA%/Microsoft/Windows/Themes/TranscodedWallpaper"
        return current ?? (FileStore.exists(cached) ? FileStore.resolve(cached) : "")
    }

    function choices(currentPath: string): var {
        const key = currentPath.replace(/\\/g, "/").toLowerCase()
        const index = key ? images.findIndex(entry => entry.path.replace(/\\/g, "/").toLowerCase() === key) : -1
        if (key && index < 0) {
            const preview = { path: currentPath, name: "Current wallpaper" }
            return { items: [preview, ...images], index: 0, previewPath: currentPath }
        }
        return { items: images, index: index, previewPath: "" }
    }

    function imageUrl(path: string): url {
        if (!path) return ""
        const normalized = path.replace(/\\/g, "/")
        const encoded = normalized.split("/").map((part, index) =>
            index === 0 && /^[a-z]:$/i.test(part) ? part : encodeURIComponent(part)).join("/")
        return (normalized.startsWith("//") ? "file:" : "file:///") + encoded
    }
}
