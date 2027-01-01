// Keep IDs from the installed app catalog so launching still uses LaunchpadApps.
// QML rebuilds this snapshot on catalog or preference changes, never on typing.
function catalog(apps, pins, hidden, aliases, counts) {
    const excluded = new Set(hidden)
    const rows = []
    for (const app of apps) {
        if (excluded.has(app.id)) continue
        const name = normalized(app.name)
        const words = name.split(/[^a-z0-9]+/).filter(Boolean)
        rows.push({ app, name, words, order: rows.length, initials: words.map(word => word[0]).join(""),
            alias: normalized(aliases[app.id] || ""), count: counts[app.id] || 0 })
    }
    rows.sort((a, b) => b.count - a.count || a.app.name.localeCompare(b.app.name) || a.order - b.order)
    const pinned = new Map(pins.map(id => [id, null]))
    const rest = []
    for (const row of rows) {
        if (pinned.has(row.app.id)) pinned.set(row.app.id, Object.assign({}, row.app, { group: "Pinned" }))
        else rest.push(Object.assign({}, row.app, { group: "All apps" }))
    }
    return { rows, all: Array.from(pinned.values()).filter(Boolean).concat(rest) }
}

function idForResult(apps, title, path) {
    const exact = apps.find(app => app.id === path)
    if (exact) return exact.id
    // Search and Launchpad use different catalogs. Avoid pinning the wrong app
    // when multiple installed apps share the search result's display name.
    const matches = apps.filter(app => app.name === title)
    return matches.length === 1 ? matches[0].id : ""
}

function normalized(text) {
    return text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
}

function score(name, term, row) {
    if (name === term) return 0
    if (name.startsWith(term)) return 1
    if (name.includes(term)) return 2
    if (!row) return 99
    if (row.initials.startsWith(term)) return 3
    if (term.length < 3) return 99
    let pos = -1
    for (let i = 0; i < term.length; ++i) {
        pos = name.indexOf(term[i], pos + 1)
        if (pos < 0) break
    }
    if (pos >= 0) return 4
    // Accept a single insertion, deletion, substitution or adjacent transposition.
    for (const word of row.words) {
        if (Math.abs(word.length - term.length) > 1) continue
        let j = 0
        while (j < term.length && term[j] === word[j]) ++j
        if (term.slice(j + 1) === word.slice(j + 1) || term.slice(j) === word.slice(j + 1)
            || term.slice(j + 1) === word.slice(j)
            || (term[j] === word[j + 1] && term[j + 1] === word[j] && term.slice(j + 2) === word.slice(j + 2))) return 5
    }
    return 99
}

function results(index, query, fuzzy, limit) {
    const term = normalized(query.trim())
    if (!term) return index.all
    // Within a score, catalog order already breaks ties by frequency and name.
    const groups = [[], [], [], [], [], []]
    for (const row of index.rows) {
        let rank = score(row.name, term, fuzzy ? row : null)
        if (row.alias) rank = Math.min(rank, score(row.alias, term, null))
        if (rank < groups.length && groups[rank].length < limit) groups[rank].push(row.app)
        if (groups[0].length === limit) break
    }
    const matches = []
    for (let rank = 0; rank < groups.length; ++rank) {
        for (const app of groups[rank]) {
            matches.push(Object.assign({}, app, { rank, group: "Search results" }))
            if (matches.length === limit) return matches
        }
    }
    return matches
}
