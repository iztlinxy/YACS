// Only these actions can be dispatched. Search text is never passed to a shell.
const actions = [
    { id: "wallpapers", title: "Wallpapers", description: "Choose a wallpaper", symbol: "wallpaper" },
    { id: "random", title: "Random wallpaper", description: "Use an image from the library", symbol: "shuffle" },
    { id: "settings", title: "Personalize", description: "Accent colors, widgets, clock and indicators", symbol: "tune" },
    { id: "controls", title: "Controls", description: "Audio, brightness and connectivity", symbol: "tune" },
    { id: "dashboard", title: "Dashboard", description: "Desktop overview", symbol: "dashboard", page: 0 },
    { id: "media", title: "Music", description: "Open the media player", symbol: "library_music", page: 1 },
    { id: "performance", title: "Performance", description: "CPU, memory, GPU, disks and network", symbol: "speed", page: 2 },
    { id: "weather", title: "Weather", description: "Find a city and view its forecast", symbol: "cloud", page: 3 },
    { id: "windows", title: "Windows", description: "Switch windows", symbol: "desktop_windows", prefix: "@ " },
    { id: "calculator", title: "Calculator", description: "Enter a calculation", symbol: "calculate", prefix: "= " },
    { id: "units", title: "Unit converter", description: "Convert units", symbol: "straighten", prefix: "~ " }
]

const searchAliases = {
    wallpapers: "fondos",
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

function matching(query) {
    const term = normalize(query)
    return actions.filter(action => action.id.includes(term) || normalize(action.title).includes(term)
        || searchAliases[action.id]?.includes(term))
}
