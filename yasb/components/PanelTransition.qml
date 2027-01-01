import QtQuick
import "../settings"

NumberAnimation {
    required property bool entering
    property: "revealProgress"
    // Leave from unset so a reversal starts at the current position.
    to: entering ? 1 : 0
    duration: entering ? Desktop.panelEnterMs : Desktop.panelExitMs
    easing.type: Easing.BezierSpline
    easing.bezierCurve: entering ? [0.2, 0, 0, 1, 1, 1] : [0.3, 0, 0.8, 0.15, 1, 1]
}
