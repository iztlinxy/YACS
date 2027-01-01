import QtQuick
import QtQuick.Layouts
import "../../settings"

UiText {
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    Layout.leftMargin: 6
    font.pixelSize: 13
    color: Caelestia.muted
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    Accessible.role: Accessible.Heading
    Accessible.name: text
}
