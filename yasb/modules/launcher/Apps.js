// Keep IDs from the installed app catalog so launching still uses LaunchpadApps.
function ordered(apps, pinnedIds, counts = {}) {
    const byId = new Map(apps.map(app => [app.id, app]))
    const pinned = new Set(pinnedIds)
    const first = Array.from(pinned).filter(id => byId.has(id))
        .map(id => Object.assign({}, byId.get(id), { group: "Pinned" }))
    const remaining = apps.filter(app => !pinned.has(app.id))
        .sort((left, right) => (counts[right.id] || 0) - (counts[left.id] || 0)
            || left.name.localeCompare(right.name))
        .map(app => Object.assign({}, app, { group: "All apps" }))
    return first.concat(remaining)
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

function score(name, term, fuzzy) {
    if (name === term) return 0
    if (name.startsWith(term)) return 1
    if (name.includes(term)) return 2
    if (!fuzzy) return 99
    const words = name.split(/[^a-z0-9]+/).filter(Boolean)
    if (words.map(word => word[0]).join("").startsWith(term)) return 3
    if (term.length < 3) return 99
    let i = 0
    for (const c of name) if (c === term[i] && ++i === term.length) return 4
    // Accept a single insertion, deletion, substitution or adjacent transposition.
    for (const word of words) {
        if (Math.abs(word.length - term.length) > 1) continue
        let j = 0
        while (j < term.length && term[j] === word[j]) ++j
        if (term.slice(j + 1) === word.slice(j + 1) || term.slice(j) === word.slice(j + 1)
            || term.slice(j + 1) === word.slice(j)
            || (term[j] === word[j + 1] && term[j + 1] === word[j] && term.slice(j + 2) === word.slice(j + 2))) return 5
    }
    return 99
}

function results(apps, pins, hidden, aliases, counts, query, fuzzy, limit) {
    const excluded = new Set(hidden)
    const visible = apps.filter(app => !excluded.has(app.id))
    const term = normalized(query.trim())
    const frequency = (a, b) => (counts[b.id] || 0) - (counts[a.id] || 0)
    if (!term) return ordered(visible, pins, counts)
    return visible.map(app => {
        const alias = aliases[app.id]
        const rank = Math.min(score(normalized(app.name), term, fuzzy),
            alias ? score(normalized(alias), term, false) : 99)
        return Object.assign({}, app, { rank, group: "Search results" })
    }).filter(app => app.rank < 99).sort((a, b) => a.rank - b.rank || frequency(a, b)
        || a.name.localeCompare(b.name)).slice(0, limit)
}
