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

function newestRelease(releases, includeBeta) {
    return releaseHistory(releases, includeBeta)[0] ?? null
}
