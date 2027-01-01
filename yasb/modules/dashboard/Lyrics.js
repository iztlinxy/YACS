function filename(artist, title) {
    const name = [artist.trim(), title.trim()].filter(Boolean).join(" - ")
    return name.replace(/[<>:"/\\|?*\x00-\x1f]/g, "_").replace(/[. ]+$/, "")
}

function parse(text, timed) {
    const rows = []
    const plain = []
    let offset = 0
    for (const line of text.replace(/^\uFEFF/, "").split(/\r?\n/)) {
        const meta = line.match(/^\[offset:([+-]?\d+)\]/i)
        if (timed && meta) offset = Number(meta[1]) / 1000
        if (timed && /^\[[a-z]+:/i.test(line)) continue
        const times = []
        const body = timed ? line.replace(/\[(\d+):(\d{2}(?:\.\d+)?)\]/g, (_, m, s) => {
            times.push(Number(m) * 60 + Number(s))
            return ""
        }).trim() : line.trim()
        if (body) plain.push({ text: body })
        for (const time of times) rows.push({ time, text: body })
    }
    for (const row of rows) row.time -= offset
    return rows.length ? rows.sort((a, b) => a.time - b.time) : plain
}

function selectTrack(results, artist, title, duration) {
    const clean = value => String(value || "").trim().toLowerCase().replace(/\s+/g, " ")
    let best = null, score = Infinity
    for (const item of results) {
        if (!item || clean(item.trackName) !== clean(title) || clean(item.artistName) !== clean(artist)) continue
        if ((item.syncedLyrics && typeof item.syncedLyrics !== "string")
            || (item.plainLyrics && typeof item.plainLyrics !== "string")) continue
        if (!item.syncedLyrics && !item.plainLyrics && item.instrumental !== true) continue
        const delta = duration > 0 && item.duration > 0 ? Math.abs(item.duration - duration) : 0
        if (delta > 5) continue
        const rank = delta + (item.syncedLyrics ? 0 : 2)
        if (rank < score) {
            score = rank
            best = item
        }
    }
    return best
}

function current(rows, seconds) {
    let low = 0, high = rows.length
    while (low < high) {
        const mid = (low + high) >> 1
        if (rows[mid].time <= seconds) low = mid + 1
        else high = mid
    }
    return low - 1
}
