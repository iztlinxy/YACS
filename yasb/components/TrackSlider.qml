import QtQuick
import QtQuick.Templates as T
import "../settings"

T.Slider {
    id: root
    property bool muted: false
    property bool prominent: false
    property real trackY: height / 2
    property real trackThickness: prominent ? 18 : 8
    property real thumbWidth: prominent ? 5 : 12
    property real thumbHeight: prominent ? 30 : 20
    property real thumbBorderWidth: prominent ? 1 : 2
    implicitHeight: 36
    focusPolicy: Qt.StrongFocus
    leftPadding: 6
    rightPadding: 6
    opacity: enabled ? 1 : 0.5

    background: Rectangle {
        x: root.leftPadding
        y: root.trackY - height / 2
        width: root.availableWidth
        height: root.trackThickness
        radius: root.prominent ? 6 : height / 2
        color: Caelestia.highest
        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: root.muted ? Caelestia.outline : Caelestia.primary
        }
    }
    handle: Rectangle {
        width: root.thumbWidth
        height: root.thumbHeight + (root.pressed || root.visualFocus ? 6 : 0)
        radius: width / 2
        x: root.leftPadding + root.visualPosition * root.availableWidth - width / 2
        y: root.trackY - height / 2
        color: Caelestia.primary
        border.width: root.thumbBorderWidth
        border.color: Caelestia.surface
    }
}
