import QtQuick
import QtQuick.Layouts

SettingsSurface {
    default property alias contents: body.data
    implicitHeight: body.implicitHeight + 24

    ColumnLayout {
        id: body
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 10
    }
}
