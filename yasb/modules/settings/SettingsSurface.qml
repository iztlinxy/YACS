import QtQuick
import "../../settings"

Rectangle {
    radius: 16
    color: Qt.alpha(Caelestia.card, Desktop.enabled("settingsTransparency") ? 0.4 : 1)
}
