function parseVersion(value) {
    if (typeof value !== "string") return null
    const match = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-beta\.([1-9]\d*))?$/.exec(value)
    return match && match[0] === value ? { value, parts: match.slice(1, 4), beta: match[4] || "" } : null
}

function compareNumber(left, right) {
    // The manifest accepts any length of decimal without leading zeros.
    return left.length - right.length || Number(left > right) - Number(left < right)
}

function compareVersions(left, right) {
    for (let index = 0; index < left.parts.length; index++) {
        const order = compareNumber(left.parts[index], right.parts[index])
        if (order !== 0) return order
    }
    if (!left.beta || !right.beta) return Number(!left.beta) - Number(!right.beta)
    return compareNumber(left.beta, right.beta)
}

function releaseHistory(releases, includeBeta) {
    const history = []
    const tags = new Set()
    for (const release of releases) {
        if (!release || release.draft || typeof release.tag_name !== "string" || !release.tag_name.startsWith("v"))
            continue
        const version = parseVersion(release.tag_name.slice(1))
        if (!version || (!includeBeta && (release.prerelease || version.beta))) continue
        if (tags.has(release.tag_name)) continue
        tags.add(release.tag_name)
        history.push({ version, tag: release.tag_name, assets: Array.isArray(release.assets) ? release.assets : [] })
    }
    return history.sort((left, right) => compareVersions(right.version, left.version))
}

// Keep the installed release visible even when it is older than the latest six.
function timeline(releases, installedVersion) {
    const limit = 6
    const rows = releases.slice(0, limit)
    const version = parseVersion(installedVersion)
    if (!version || !rows.length || rows.some(row => row.version.value === installedVersion))
        return rows

    const published = releases.find(row => row.version.value === installedVersion)
    const entry = published ?? { version, tag: "v" + installedVersion, localOnly: true }
    if (rows.length === limit) rows.pop()
    const index = rows.findIndex(row => compareVersions(version, row.version) > 0)
    rows.splice(index < 0 ? rows.length : index, 0, entry)
    return rows
}
