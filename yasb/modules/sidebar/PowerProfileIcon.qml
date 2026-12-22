import QtQuick
import "../../settings"

MaterialIcon {
    property string profile: "balanced"
    text: profile === "saver" ? Symbols.energy_savings_leaf
        : profile === "performance" ? Symbols.rocket_launch : Symbols.balance
    font.pixelSize: Math.min(width, height)
}
