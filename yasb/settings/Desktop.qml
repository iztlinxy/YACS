pragma Singleton

import QtQml
import Yasb

QtObject {
    // Shared by all bars. Only explicit overrides are stored outside the repository.
    readonly property string file: "%LOCALAPPDATA%/YASB/data/IztliDots/preferences.json"
    readonly property var options: [
        { key: "wallpaperPreview", initial: true },
        { key: "darkTheme", initial: true },
        { key: "settingsTransparency", initial: true },
        { key: "updateIndicator", initial: true },
        { key: "launcherSearchTop", group: "launcher", label: "Search bar at the top", initial: false },
        { key: "launcherIcons", group: "launcher", label: "Show result icons", initial: true },
        { key: "launcherDescriptions", group: "launcher", label: "Show result descriptions", initial: true },
        { key: "launcherPinning", group: "launcher", label: "Pinned apps", initial: true },
        { key: "clock24", group: "bar", label: "24-hour clock", initial: false },
        { key: "dashboardHover", group: "panels", label: "Open the top panel on hover", initial: true },
        { key: "keyboard", group: "bar", label: "Keyboard and Caps Lock", initial: true },
        { key: "volume", group: "bar", label: "Volume in the bar", initial: true },
        { key: "microphone", group: "bar", label: "Microphone in the bar", initial: false },
        { key: "network", group: "bar", label: "Network", initial: true },
        { key: "bluetooth", group: "bar", label: "Bluetooth", initial: true },
        { key: "logitechMouse", group: "bar", label: "Logitech mouse", initial: true },
        { key: "battery", group: "bar", label: "Battery", initial: true },
        { key: "powerPlans", group: "bar", label: "Power plans", initial: true },
        { key: "visualizer", group: "panels", label: "Music visualiser", initial: true },
        { key: "lyrics", group: "services", label: "Lyrics", initial: true },
        { key: "onlineLyrics", group: "services", label: "Automatic lyrics", initial: true },
        { key: "clipboardHistory", group: "services", label: "Clipboard history", initial: false },
        { key: "desktopClock", group: "desktop", label: "Clock over the wallpaper", initial: false },
        { key: "desktopVisualizer", group: "desktop", label: "Visualiser over the wallpaper", initial: false },
        { key: "osd", group: "panels", label: "Level indicators", initial: true },
        { key: "eventBanners", group: "panels", label: "Notifications and action banners", initial: true },
        { key: "micOsd", group: "panels", label: "Microphone indicator", initial: false }
    ]
    readonly property int frameLine: 8
    readonly property int hoverDelay: 180
    readonly property int closeDelay: 450
    readonly property int osdDuration: 2000
    readonly property int volumeStep: 5
    readonly property var regionLocales: ["en_US", "en_GB", "es_ES", "es_MX", "fr_FR", "de_DE", "pt_BR"]
    readonly property string localeName: regionLocales.includes(overrides.localeName) ? overrides.localeName : "en_US"
    readonly property string weatherUnits: overrides.weatherUnits === "imperial" ? "imperial" : "metric"
    readonly property string systemTemperatureUnit: overrides.systemTemperatureUnit === "fahrenheit" ? "fahrenheit" : "celsius"
    readonly property string updateChannel: ["stable", "beta"].includes(overrides.updateChannel) ? overrides.updateChannel : "auto"
    readonly property string wallpaperFolder: typeof overrides.wallpaperFolder === "string" ? overrides.wallpaperFolder : ""
    readonly property string wallhavenDownloadFolder: typeof overrides.wallhavenDownloadFolder === "string" && overrides.wallhavenDownloadFolder.trim()
        ? overrides.wallhavenDownloadFolder : "%USERPROFILE%/Pictures/Wallhaven"
    readonly property string launcherKey: "alt+space"
    readonly property string controlsKey: "alt+c"
    readonly property string dashboardKey: "alt+b"
    readonly property string settingsKey: "alt+z"
    readonly property string shortcutsKey: "alt+shift+b"
    property var overrides: ({})
    readonly property var pinnedApps: Array.isArray(overrides.launcherPinnedApps)
        ? Array.from(new Set(overrides.launcherPinnedApps.filter(id => typeof id === "string" && id.trim()))) : []
    readonly property var activePinnedApps: enabled("launcherPinning") ? pinnedApps : []
    property var wallpaperPalette: null
    property string warning: ""
    signal openControls(string screenName)
    signal openSettings(string screenName)
    signal openSettingsPage(string screenName, string pageTitle)
    signal toggleSettings(string screenName)
    signal openDashboard(string screenName, int page)

    readonly property string lyricsFolder: overrides.lyricsFolder || "%USERPROFILE%/Music/Lyrics"

    function enabled(key: string): bool {
        const value = overrides[key]
        if (typeof value === "boolean") return value
        return options.find(entry => entry.key === key)?.initial ?? false
    }

    function save(values: var) {
        overrides = values
        warning = FileStore.write(file, JSON.stringify(values, null, 2))
            ? "" : "Could not save preferences."
    }

    function toggle(key: string) {
        const next = Object.assign({}, overrides)
        next[key] = !enabled(key)
        save(next)
    }

    function setRegionLocale(value: string) {
        if (!regionLocales.includes(value)) return
        const next = Object.assign({}, overrides)
        next.localeName = value
        save(next)
    }

    function setWeatherUnits(value: string) {
        if (value !== "metric" && value !== "imperial") return
        const next = Object.assign({}, overrides)
        next.weatherUnits = value
        save(next)
    }

    function setSystemTemperatureUnit(value: string) {
        if (value !== "celsius" && value !== "fahrenheit") return
        const next = Object.assign({}, overrides)
        next.systemTemperatureUnit = value
        save(next)
    }

    function setUpdateChannel(value: string) {
        if (!["stable", "beta"].includes(value)) return
        const next = Object.assign({}, overrides)
        next.updateChannel = value
        save(next)
    }

    function setWallpaperFolders(library: string, downloads: string): bool {
        library = library.trim()
        downloads = downloads.trim()
        // Accept absolute Windows paths, network shares and environment variables.
        const absolute = /^(?:[a-z]:[\\/]|[\\/]{2}[^\\/]+[\\/][^\\/]+|%[^%]+%[\\/])/i
        if ([library, downloads].some(path => path && (!absolute.test(path) || /[\r\n]/.test(path)))) return false
        const next = Object.assign({}, overrides)
        if (library) next.wallpaperFolder = library
        else delete next.wallpaperFolder
        if (downloads) next.wallhavenDownloadFolder = downloads
        else delete next.wallhavenDownloadFolder
        save(next)
        return true
    }

    function togglePinnedApp(id: string) {
        if (!enabled("launcherPinning") || !id.trim()) return
        const next = Object.assign({}, overrides)
        next.launcherPinnedApps = pinnedApps.includes(id)
            ? pinnedApps.filter(appId => appId !== id) : [...pinnedApps, id]
        save(next)
    }

    Component.onCompleted: {
        try {
            const data = JSON.parse(FileStore.read(file) || "{}")
            if (!data || Array.isArray(data) || typeof data !== "object") throw new Error()
            overrides = data
        } catch (error) {
            warning = "Preferences are invalid. Default settings are active."
        }
    }
}
