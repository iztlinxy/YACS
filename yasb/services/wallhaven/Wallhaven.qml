pragma Singleton

import QtQml
import Yasb
import "../" as Services
import "../../settings"

QtObject {
    id: root
    readonly property string clientPath: FileStore.resolve(Qt.resolvedUrl("WallhavenClient.exe").toString())
    readonly property string downloadFolder: FileStore.resolve(Desktop.wallhavenDownloadFolder)
    readonly property string thumbnailFolder: FileStore.resolve("%LOCALAPPDATA%/YASB/data/IztliDots/wallhaven-thumbnails")
    readonly property string previewFolder: FileStore.resolve("%LOCALAPPDATA%/YASB/data/IztliDots/wallhaven-previews")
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
    property var batchResults: []
    property int batchPage: 0
    property int batchSize: 24
    property int requestedPage: 1
    property string previewId: ""
    property string loadingPreviewId: ""
    property var previews: ({})
    property string previewError: ""
    readonly property bool previewing: previewJob.running
    readonly property bool rateLimited: !ready && throttle.interval > 1600
    // Timer.restart() briefly flips running off. Recheck after the restart.
    onReadyChanged: if (ready) Qt.callLater(resumeRequests)
    function resumeRequests() {
        if (!ready) return
        loadNextThumbnail()
        loadPreview()
    }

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
            const size = response.pageSize ?? 24
            if (!Number.isInteger(size) || size < 4 || size > 100 || size % 4 !== 0) {
                root.error = "Wallhaven returned an unreadable page size."
                return
            }
            root.batchSize = size
            root.batchResults = response.items
            // Keep navigation within a batch fast without retaining every past search.
            if (Object.keys(root.thumbnails).length >= 256) root.thumbnails = root.batchPaths(root.thumbnails)
            if (Object.keys(root.previews).length >= 64) root.previews = root.batchPaths(root.previews)
            root.batchPage = response.page
            root.total = response.total ?? response.items.length
            root.lastPage = Math.max(1, Math.min(Math.ceil(root.total / 4), response.lastPage * (size / 4)))
            root.searched = true
            root.showPage(root.requestedPage)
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
    readonly property Process previewJob: Process {
        format: "json"
        timeout: 125000
        onFinished: code => root.finishPreview(root.readResponse(output, code))
        onFailed: root.finishPreview({ error: root.serviceFailure("The full preview could not be loaded. Try again.") })
    }

    function batchPaths(paths: var): var {
        const kept = {}
        for (const item of batchResults) {
            if (paths[item.id]) kept[item.id] = paths[item.id]
        }
        if (previewId && paths[previewId]) kept[previewId] = paths[previewId]
        return kept
    }

    function preview(item: var) {
        previewId = item?.id ?? ""
        previewError = ""
        if (previews[previewId] && !FileStore.exists(previews[previewId])) forgetPreview()
        loadPreview()
    }
    function forgetPreview() {
        const next = Object.assign({}, previews)
        delete next[previewId]
        previews = next
    }
    function retryPreview() {
        if (!previewId || previewJob.running || !ready) return
        previewError = ""
        forgetPreview()
        loadPreview(true)
    }
    function loadPreview(refresh = false) {
        if (!previewId || previews[previewId] || previewJob.running || previewError || !ready) return
        loadingPreviewId = previewId
        previewJob.command = command(refresh ? "RefreshPreview" : "Download").concat(["-Id", previewId, "-Destination", previewFolder])
        throttle.interval = 1600
        throttle.restart()
        previewJob.run()
    }
    function finishPreview(response: var) {
        const id = loadingPreviewId
        limit(response)
        if (response.id === id && typeof response.path === "string" && FileStore.exists(response.path)) {
            const next = Object.assign({}, previews)
            next[id] = Services.WallpaperCatalog.imageUrl(response.path)
            previews = next
        } else if (previewId === id) {
            previewError = response.error || "The full preview could not be loaded. Try again."
        }
        loadingPreviewId = ""
        Qt.callLater(loadPreview)
    }

    function showPage(targetPage: int) {
        const offset = ((targetPage - 1) % (batchSize / 4)) * 4
        results = batchResults.slice(offset, offset + 4)
        page = targetPage
        const missing = results.filter(item => !thumbnails[item.id] || !FileStore.exists(thumbnails[item.id]))
        if (missing.some(item => thumbnails[item.id])) {
            const next = Object.assign({}, thumbnails)
            for (const item of missing) delete next[item.id]
            thumbnails = next
        }
        thumbnailQueue = missing.map(item => item.id)
        loadNextThumbnail()
    }

    function loadNextThumbnail() {
        if (rateLimited || thumbnailJob.running || !thumbnailQueue.length) return
        thumbnailId = thumbnailQueue[0]
        thumbnailQueue = thumbnailQueue.slice(1)
        thumbnailJob.command = command("Thumbnail").concat(["-Id", thumbnailId, "-Destination", thumbnailFolder])
        thumbnailJob.run()
    }
    function finishThumbnail(response: var) {
        if (response.retryAfter > 0) {
            limit(response)
            if (thumbnailId && results.some(item => item.id === thumbnailId) && !thumbnailQueue.includes(thumbnailId))
                thumbnailQueue = [thumbnailId].concat(thumbnailQueue)
            thumbnailId = ""
            return
        }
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
            throttle.interval = Math.min(300000, Math.max(2000, response.retryAfter * 1000))
            throttle.restart()
        }
    }
    function search(text, minimum, category, order, targetPage, refresh = false) {
        if (searching) return
        const targetBatch = Math.floor((targetPage - 1) / (batchSize / 4)) + 1
        if (!refresh && targetBatch === batchPage && query === text.trim() && resolution === minimum && categories === category && sorting === order) {
            error = ""
            showPage(targetPage)
            return
        }
        if (!ready) return
        requestedPage = targetPage
        batchPage = 0
        batchResults = []
        query = text.trim()
        resolution = minimum
        categories = category
        sorting = order
        error = ""
        results = []
        thumbnailQueue = []
        searchJob.command = command("Search").concat(query ? ["-Query", query] : [], resolution ? ["-Resolution", resolution] : [],
            ["-Categories", categories, "-Sorting", sorting, "-Page", String(targetBatch)])
        throttle.interval = 1600
        throttle.restart()
        searchJob.run()
    }
    function download(item, apply, width = 0, height = 0, cropX = 0.5, cropY = 0.5) {
        if (downloading || !ready || !/^[a-z0-9]{6}$/.test(item?.id ?? "")) return
        downloadError = ""
        message = ""
        savedPath = ""
        pendingDownload = { id: item.id, apply: apply }
        downloadJob.command = command("Download").concat(["-Id", item.id, "-Destination", downloadFolder])
            .concat(width > 0 && height > 0 ? ["-Width", String(width), "-Height", String(height),
                "-CropX", String(cropX), "-CropY", String(cropY)] : [])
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
