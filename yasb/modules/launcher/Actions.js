// Only these actions can be dispatched. Search text is never passed to a shell.
const actions = [
    { id: "wallpapers", title: "Wallpapers", description: "Choose a wallpaper", symbol: "wallpaper" },
    { id: "scheme", title: "Colour schemes", description: "Choose a scheme and flavour", symbol: "palette" },
    { id: "random", title: "Random wallpaper", description: "Use an image from the library", symbol: "shuffle" },
    { id: "settings", title: "Personalize", description: "Accent colors, widgets, clock and indicators", symbol: "tune" },
    { id: "controls", title: "Controls", description: "Audio, brightness and connectivity", symbol: "tune" },
    { id: "dashboard", title: "Dashboard", description: "Desktop overview", symbol: "dashboard", page: 0 },
    { id: "media", title: "Music", description: "Open the media player", symbol: "library_music", page: 1 },
    { id: "performance", title: "Performance", description: "CPU, memory, GPU, disks and network", symbol: "speed", page: 2 },
    { id: "weather", title: "Weather", description: "Find a city and view its forecast", symbol: "cloud", page: 3 },
    { id: "windows", title: "Windows", description: "Switch windows", symbol: "desktop_windows", tool: "windows" },
    { id: "calculator", title: "Calculator", description: "Enter a calculation", symbol: "calculate", tool: "calculator" },
    { id: "units", title: "Unit converter", description: "Convert units", symbol: "straighten", tool: "units" }
]

const searchAliases = {
    wallpapers: "fondos",
    scheme: "esquemas",
    random: "fondo aleatorio",
    settings: "personalizar",
    controls: "controles",
    media: "musica",
    performance: "rendimiento",
    weather: "clima",
    windows: "ventanas",
    calculator: "calculadora",
    units: "conversor"
}

function normalize(value) {
    return value.trim().toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
}

function availableAlias(id, value, aliases) {
    const key = normalize(value)
    if (!key) return true
    // The launcher routes these terms before dispatching individual actions.
    if (/^(scheme|esquemas)(\s|$)/.test(key)) return false
    return !actions.some(action => action.id !== id && (
        action.id === key || normalize(action.title) === key || searchAliases[action.id] === key
        || normalize(aliases[action.id] || "") === key))
}

function matching(query, aliases = {}) {
    const term = normalize(query)
    if (!term) return actions.filter(action => !action.tool)
    const matches = actions.filter(action => action.id.includes(term) || normalize(action.title).includes(term)
        || searchAliases[action.id]?.includes(term) || normalize(aliases[action.id] || "").includes(term))
    const exact = matches.find(action => action.id === term)
        || matches.find(action => normalize(aliases[action.id] || "") === term)
    return exact ? [exact].concat(matches.filter(action => action !== exact)) : matches
}
