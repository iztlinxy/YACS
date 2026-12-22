import QtQuick
import "../../components" as Local
import "../../modules/sidebar" as Sidebar

Local.BarItem {
    id: root
    implicitWidth: bar.width
    implicitHeight: sections.implicitHeight
    Column {
        id: sections
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        spacing: root.bar.height < 640 ? 5 : 10
        Sidebar.SidebarTray { bar: root.bar; anchors.horizontalCenter: parent.horizontalCenter }
        Sidebar.SidebarClock { bar: root.bar; width: parent.width }
        Sidebar.SidebarStatus { bar: root.bar; anchors.horizontalCenter: parent.horizontalCenter }
        Sidebar.SidebarPower {
            bar: root.bar
            anchors.horizontalCenter: parent.horizontalCenter
            width: 28
        }
    }
}
