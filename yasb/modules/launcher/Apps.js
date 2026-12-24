// Keep IDs from the installed app catalog so launching still uses LaunchpadApps.
function ordered(apps, pinnedIds) {
    const byId = new Map(apps.map(app => [app.id, app]))
    const pinned = new Set(pinnedIds)
    const first = Array.from(pinned).filter(id => byId.has(id))
        .map(id => Object.assign({}, byId.get(id), { group: "Pinned" }))
    const remaining = apps.filter(app => !pinned.has(app.id))
        .slice().sort((left, right) => left.name.localeCompare(right.name))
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
