pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../../settings"

Column {
    id: timeline
    required property var history
    required property string installedVersion
    signal releaseRequested(string tag)
    signal revealRequested(Item item)

    Repeater {
        model: timeline.history
        delegate: Button {
            id: releaseEntry
            required property var modelData
            required property int index
            readonly property bool installed: modelData.version.value === timeline.installedVersion
            objectName: "release_" + modelData.tag
            width: timeline.width
            height: 34
            leftPadding: 30
            rightPadding: 8
            text: modelData.tag
            enabled: !modelData.localOnly
            hoverEnabled: enabled
            Accessible.name: text + (installed ? ", installed version" : "") + (enabled ? ". View release." : "")
            onClicked: timeline.releaseRequested(modelData.tag)
            onActiveFocusChanged: if (activeFocus) timeline.revealRequested(releaseEntry)

            background: Rectangle {
                radius: 10
                color: releaseEntry.hovered ? Caelestia.high : "transparent"
                border.width: releaseEntry.visualFocus ? 1 : 0
                border.color: Caelestia.primary
            }
            Rectangle {
                x: 8
                y: releaseEntry.index === 0 ? 17 : 0
                width: 1
                height: timeline.history.length === 1 ? 0
                    : releaseEntry.index === 0 || releaseEntry.index === timeline.history.length - 1 ? 17 : 34
                color: Caelestia.divider
            }
            Rectangle {
                x: 8.5 - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 29
                height: width
                radius: width / 2
                color: releaseEntry.installed ? Caelestia.primaryContainer : "transparent"
                Rectangle {
                    anchors.centerIn: parent
                    width: releaseEntry.installed ? 15 : 5
                    height: width
                    radius: width / 2
                    color: releaseEntry.installed ? Caelestia.primary : Caelestia.divider
                }
            }
            contentItem: RowLayout {
                spacing: 6
                MaterialIcon {
                    text: Symbols.sell
                    font.pixelSize: 15
                    color: releaseEntry.installed ? Caelestia.text : Caelestia.muted
                }
                UiText {
                    textFormat: Text.PlainText
                    Layout.minimumWidth: 0
                    Layout.fillWidth: true
                    text: releaseEntry.text
                    font.pixelSize: 12
                    color: releaseEntry.installed ? Caelestia.text : Caelestia.muted
                    elide: Text.ElideRight
                    wrapMode: Text.NoWrap
                }
            }
        }
    }
}
