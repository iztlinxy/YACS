pragma Singleton

import QtQml
import Yasb
import "../" as Services

QtObject {
    id: root
    readonly property string clientPath: FileStore.resolve(Qt.resolvedUrl("WallhavenClient.exe").toString())
    readonly property string downloadFolder: FileStore.resolve("%USERPROFILE%/Pictures/Wallhaven")
    readonly property string thumbnailFolder: FileStore.resolve("%LOCALAPPDATA%/YASB/data/IztliDots/wallhaven-thumbnails")
    readonly property bool searching: searchJob.running
    readonly property bool downloading: downloadJob.running
    readonly property bool ready: !throttle.running
    property var results: []
    property var thumbnails: ({})
    property var thumbnailQueue: []
    property string thumbnailId: ""
    property int page: 1
    property int lastPage: 1
    property int total: 0
    property bool searched: false
    property string query: ""
    property string resolution: ""
    property string categories: "111"
    property string sorting: "date_added"
    property string error: ""
    property string downloadError: ""
    property string message: ""
    property string savedPath: ""
    property var pendingDownload: null

    readonly property Timer throttle: Timer { interval: 1600 }
    readonly property Process searchJob: Process {
        format: "json"
        timeout: 35000
        onFinished: code => {
            const response = root.readResponse(output, code)
            if (response.error) { root.error = response.error; root.limit(response); return }
            if (!Array.isArray(response.items) || !Number.isInteger(response.page) || !Number.isInteger(response.lastPage)) {
                root.error = "Wallhaven returned an unreadable result list."
                return
            }
            root.results = response.items
            root.page = response.page
            root.lastPage = response.lastPage
            root.total = response.total ?? response.items.length
            root.searched = true
            root.thumbnailQueue = response.items.filter(item => !root.thumbnails[item.id]).map(item => item.id)
            root.loadNextThumbnail()
        }
        onFailed: root.error = root.serviceFailure("The Wallhaven search did not finish. Check your connection and try again.")
    }
    readonly property Process downloadJob: Process {
        format: "json"
        timeout: 125000
        onFinished: code => root.finishDownload(root.readResponse(output, code))
        onFailed: {
            root.pendingDownload = null
            root.downloadError = root.serviceFailure("The download did not finish. Check your connection and try again.")
        }
    }
    readonly property Process thumbnailJob: Process {
        format: "json"
        timeout: 22000
        onFinished: code => root.finishThumbnail(root.readResponse(output, code))
        onFailed: root.finishThumbnail({})
    }

    function loadNextThumbnail() {
        if (thumbnailJob.running || !thumbnailQueue.length) return
        thumbnailId = thumbnailQueue[0]
        thumbnailQueue = thumbnailQueue.slice(1)
        thumbnailJob.command = command("Thumbnail").concat(["-Id", thumbnailId, "-Destination", thumbnailFolder])
        thumbnailJob.run()
    }
    function finishThumbnail(response: var) {
        if (thumbnailId) {
            const next = Object.assign({}, thumbnails)
            next[thumbnailId] = response.id === thumbnailId && typeof response.path === "string" && FileStore.exists(response.path)
                ? Services.WallpaperCatalog.imageUrl(response.path) : ""
            if (next[thumbnailId]) thumbnailQueue = thumbnailQueue.filter(id => id !== thumbnailId)
            thumbnails = next
            thumbnailId = ""
        }
        Qt.callLater(loadNextThumbnail)
    }

    function command(operation: string): var {
        return [clientPath, "-Operation", operation]
    }
    function serviceFailure(message: string): string {
        return FileStore.exists(clientPath) ? message
            : "The Wallhaven service is missing. Re-extract the complete YACS release ZIP."
    }
    function readResponse(output: string, code: int): var {
        try {
            const value = code === 0 ? JSON.parse(output) : null
            if (value && typeof value === "object" && !Array.isArray(value)) return value
        } catch (error) { }
        return { error: "Wallhaven did not return a readable response. Try again." }
    }
    function limit(response: var) {
        if (response.retryAfter > 0) {
            throttle.interval = Math.min(300000, Math.max(1600, response.retryAfter * 1000))
            throttle.restart()
        }
    }
    function search(text: string, minimum: string, category: string, order: string, targetPage: int) {
        if (searching || !ready) return
        query = text.trim()
        resolution = minimum
        categories = category
        sorting = order
        error = ""
        results = []
        thumbnailQueue = []
        searchJob.command = command("Search").concat(query ? ["-Query", query] : [], resolution ? ["-Resolution", resolution] : [],
            ["-Categories", categories, "-Sorting", sorting, "-Page", String(targetPage)])
        throttle.interval = 1600
        throttle.restart()
        searchJob.run()
    }
    function download(item: var, apply: bool) {
        if (downloading || !ready || !/^[a-z0-9]{6}$/.test(item?.id ?? "")) return
        downloadError = ""
        message = ""
        savedPath = ""
        pendingDownload = { id: item.id, apply: apply }
        downloadJob.command = command("Download").concat(["-Id", item.id, "-Destination", downloadFolder])
        throttle.interval = 1600
        throttle.restart()
        downloadJob.run()
    }
    function finishDownload(response: var) {
        const pending = pendingDownload
        pendingDownload = null
        if (response.error) { downloadError = response.error; limit(response); return }
        if (!pending || response.id !== pending.id || typeof response.path !== "string" || !FileStore.exists(response.path)) {
            downloadError = "The downloaded wallpaper could not be found. Try again."
            return
        }
        savedPath = response.path
        Services.WallpaperCatalog.refresh()
        if (pending.apply && !Services.WallpaperCatalog.applyWallpaper(savedPath)) {
            downloadError = "Downloaded, but Windows could not apply the wallpaper. You can retry from the launcher."
            return
        }
        message = pending.apply ? "Wallpaper downloaded and applied." : "Wallpaper saved to " + savedPath
    }
}
