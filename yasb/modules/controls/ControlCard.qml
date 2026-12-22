pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../settings"

Rectangle {
    id: root
    required property string glyph
    required property string title
    required property string subtitle
    property bool highlighted: false
    property bool accentIcon: false
    property Component action: null
    property Component details: null
    implicitHeight: content.implicitHeight + 28
    radius: 20
    color: Caelestia.card

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            Rectangle {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: 22
                color: root.accentIcon ? Caelestia.primary : root.highlighted ? Caelestia.primaryContainer : Caelestia.high
                MaterialIcon {
                    anchors.centerIn: parent
                    text: root.glyph
                    font.pixelSize: 20
                    color: root.accentIcon ? Caelestia.primaryInk : Caelestia.text
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                UiText {
                    Layout.fillWidth: true
                    text: root.title
                    color: Caelestia.text
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                UiText {
                    Layout.fillWidth: true
                    text: root.subtitle
                    textFormat: Text.PlainText
                    color: Caelestia.muted
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }
            Loader {
                active: root.action !== null
                visible: active
                sourceComponent: root.action
            }
        }
        Loader {
            Layout.fillWidth: true
            active: root.details !== null
            visible: active
            sourceComponent: root.details
        }
    }
}
