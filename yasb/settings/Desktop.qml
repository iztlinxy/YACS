pragma Singleton

import QtQml
import Yasb
import "../modules/launcher/Actions.js" as Actions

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
        { key: "launcherFuzzy", label: "Fuzzy app search", initial: true },
        { key: "launcherFrequent", label: "Rank frequently launched apps", initial: false },
        { key: "launcherEmoji", label: "Emoji", initial: true },
        { key: "launcherWeb", label: "Web search (Google)", initial: false },
        { key: "launcherFiles", label: "File search", initial: false },
        { key: "clock24", group: "bar", label: "24-hour clock", initial: false },
        { key: "reduceMotion", group: "panels", label: "Reduce panel motion", initial: false },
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
    readonly property bool reducedMotion: enabled("reduceMotion")
    readonly property string noticeScreen: typeof overrides.noticeScreen === "string" ? overrides.noticeScreen : ""
    readonly property int panelEnterMs: reducedMotion ? 0 : 260
    readonly property int panelExitMs: reducedMotion ? 0 : 160
    readonly property int selectionMs: reducedMotion ? 0 : 210
    readonly property int feedbackMs: reducedMotion ? 0 : 120
    readonly property int hoverDelay: 180
    readonly property int closeDelay: 450
    readonly property int osdDuration: 2000
    // Only manual diagnostics need to watch for test requests. Never persist this.
    readonly property Timer noticeTestWindow: Timer { interval: 300000 }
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
    readonly property var launcherTools: [
        { id: "actions", label: "YACS actions", prefix: ">" },
        { id: "windows", label: "Windows", prefix: "@" },
        { id: "calculator", label: "Calculator", prefix: "=" },
        { id: "units", label: "Unit converter", prefix: "~" },
        { id: "clipboard", label: "Clipboard history", prefix: "cb", option: "clipboardHistory" },
        { id: "emoji", label: "Emoji", prefix: ":", option: "launcherEmoji" },
        { id: "web", label: "Web search (Google)", prefix: "?", option: "launcherWeb" },
        { id: "files", label: "File search", prefix: "/", option: "launcherFiles" }
    ]
    readonly property var prefixes: {
        const result = {}
        for (const tool of launcherTools) result[tool.id] = tool.prefix
        for (const tool of launcherTools) {
            const prefix = overrides.launcherPrefixes?.[tool.id]
            if (validPrefix(prefix) && !Object.values(result).includes(prefix)) result[tool.id] = prefix
        }
        return result
    }
    readonly property var hiddenApps: Array.isArray(overrides.hiddenApps) ? overrides.hiddenApps : []
    readonly property var actionAliases: cleanAliases(overrides.actionAliases, true)
    readonly property var appAliases: cleanAliases(overrides.appAliases, false)
    readonly property var launchCounts: enabled("launcherFrequent") ? overrides.launchCounts ?? ({}) : ({})
    readonly property int resultLimit: [10, 20, 40, 80].includes(overrides.resultLimit) ? overrides.resultLimit : 40
    readonly property int launcherWidth: [500, 600, 720].includes(overrides.launcherWidth) ? overrides.launcherWidth : 600

    function setPreference(key: string, value: var) {
        const next = Object.assign({}, overrides)
        if (value === null) delete next[key]
        else next[key] = value
        save(next)
    }
    function validPrefix(value) {
        return typeof value === "string" && /^(?:[a-z]{1,6}|[!@#$%^&?\/:;=~+><|.-])$/.test(value)
    }
    function setPrefix(id: string, value: string): bool {
        if (prefixes[id] === value) return true
        if (!validPrefix(value) || launcherTools.some(tool => tool.id !== id
            && (prefixes[tool.id] === value || tool.prefix === value))) return false
        setPreference("launcherPrefixes", Object.assign({}, prefixes, { [id]: value }))
        return true
    }
    function launcherTool(text: string): string {
        for (const tool of launcherTools) {
            const prefix = prefixes[tool.id]
            if (text.startsWith(prefix) && (!tool.option || enabled(tool.option))
                && (!/^[a-z]/.test(prefix) || text === prefix || text.startsWith(prefix + " "))) return tool.id
        }
        return ""
    }
    function toggleHidden(id: string) {
        setPreference("hiddenApps", hiddenApps.includes(id) ? hiddenApps.filter(item => item !== id) : [...hiddenApps, id])
    }
    function cleanAliases(values, action) {
        const result = {}
        if (!values || typeof values !== "object" || Array.isArray(values)) return result
        for (const id of Object.keys(values)) {
            const value = values[id]
            if (typeof value !== "string" || !value.trim()) continue
            if (!action || Actions.availableAlias(id, value, result)) result[id] = value.trim()
        }
        return result
    }
    function setAlias(id: string, aliasText: string, action = false): bool {
        if (action && !Actions.availableAlias(id, aliasText, actionAliases)) return false
        const next = Object.assign({}, action ? actionAliases : appAliases)
        if (aliasText.trim()) next[id] = aliasText.trim()
        else delete next[id]
        setPreference(action ? "actionAliases" : "appAliases", next)
        return true
    }
    function recordLaunch(id: string) {
        if (enabled("launcherFrequent"))
            setPreference("launchCounts", Object.assign({}, launchCounts, { [id]: (launchCounts[id] || 0) + 1 }))
    }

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

    function resolveNoticeScreen(screens: var): string {
        for (let i = 0; i < screens.length; ++i) {
            if (noticeScreen && screens[i].name === noticeScreen) return noticeScreen
        }
        return screens[0]?.name ?? ""
    }

    function setNoticeScreen(name: string) {
        const next = Object.assign({}, overrides)
        if (name) next.noticeScreen = name
        else delete next.noticeScreen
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
