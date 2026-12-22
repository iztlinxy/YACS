pragma Singleton
import QtQml

QtObject {
    property var widths: ({})

    function setWidth(screenName, edge, width) {
        if ((edge !== "left" && edge !== "right") || width <= 0) return
        const previous = widths[screenName] || {}
        if (previous[edge] === width) return
        const next = Object.assign({}, widths)
        next[screenName] = Object.assign({}, previous)
        next[screenName][edge] = width
        widths = next
    }
}
