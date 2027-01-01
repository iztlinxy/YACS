const styles = [
    { id: "default", strength: 1, accent: 1, label: "Default", description: "Original wallpaper colours" },
    { id: "contrast", strength: 1.15, accent: 1.35, label: "Contrast", description: "Stronger separation between text and surfaces" },
    { id: "soft", strength: 0.46, accent: 0.62, label: "Soft", description: "Muted colours and gentle surface transitions" }
]

function resolve(id) {
    if (typeof id !== "string") return "default"
    const key = id.split("/").pop()
    if (key === "expressive") return "contrast"
    if (key === "vibrant") return "soft"
    return styles.some(style => style.id === key) ? key : "default"
}

function build(dark, light) {
    const schemes = {}
    for (const style of styles) {
        schemes[style.id] = {
            dark: palette(dark, style, true),
            light: palette(light, style, false)
        }
    }
    return schemes
}

// Each pair gives the light then dark sRGB gray level for the role.
const ramp = {
    lowest: [255, 14], surface: [248, 20], low: [241, 28], frame: [229, 32],
    card: [236, 42], control: [223, 50], hover: [216, 58], pressed: [199, 65],
    selection: [207, 74], divider: [172, 87], outline: [88, 165],
    text: [24, 246], muted: [66, 207], ink: [255, 18],
    accent: [28, 248], secondary: [77, 191]
}

function linear(value) {
    return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4)
}

function channel(value) {
    const c = Math.max(0, Math.min(1, value))
    return Math.round(255 * (c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055)) / 255
}

function luminance(color) {
    return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
}

function limitStrength(delta, target, strength) {
    if (delta > 0) return Math.min(strength, (1 - target) / delta)
    if (delta < 0) return Math.min(strength, -target / delta)
    return strength
}

function tint(color, target, strength) {
    const gray = luminance(color)
    const r = linear(color.r) - gray, g = linear(color.g) - gray, b = linear(color.b) - gray
    strength = limitStrength(r, target, strength)
    strength = limitStrength(g, target, strength)
    strength = limitStrength(b, target, strength)
    return Qt.rgba(channel(target + strength * r), channel(target + strength * g), channel(target + strength * b), 1)
}

function palette(base, style, dark) {
    const result = {}
    const seed = Qt.color(base.accent.toString())
    if (style.id === "default" && seed.hslSaturation >= 0.06) return base
    const hue = seed.hslSaturation < 0.06 ? 220 / 360 : seed.hslHue
    for (const role of Object.keys(ramp)) {
        const gray = ramp[role][dark ? 1 : 0] / 255
        const secondary = role === "secondary"
        const accent = role === "accent" || secondary
        const selected = role === "selection" || role === "pressed"
        let color = Qt.color(base[role].toString())
        let target = luminance(color)
        if ((accent || selected) && seed.hslSaturation < 0.06)
            color = Qt.hsla(hue, 0.65, dark ? 0.72 : 0.4, 1)

        if (style.id === "contrast") {
            // Expand the tonal range around the midpoint in sRGB.
            target = accent ? (dark ? 0.78 : 0.034) : linear(Math.max(0, Math.min(1, 0.5 + (gray - 0.5) * 1.22)))
        } else if (style.id === "soft") {
            target = linear(0.5 + (gray - 0.5) * 0.82)
        }
        result[role] = tint(color, target, accent ? style.accent : style.strength)
    }

    let edge = dark ? 0 : 1
    for (const key of ["frame", "surface", "card", "control", "hover", "pressed", "selection"]) {
        const value = luminance(result[key])
        edge = dark ? Math.max(edge, value) : Math.min(edge, value)
    }
    for (const role of ["text", "muted", "accent", "secondary", "outline"]) {
        const ratio = role === "outline" ? 3.05 : style.id === "contrast" ? 7.15 : style.id === "soft" ? 4.65 : 4.55
        const threshold = dark ? (edge + 0.05) * ratio - 0.05 : (edge + 0.05) / ratio - 0.05
        const current = luminance(result[role])
        if (dark ? current < threshold : current > threshold)
            result[role] = tint(result[role], Math.max(0, Math.min(1, threshold)), 1)
    }
    return result
}
