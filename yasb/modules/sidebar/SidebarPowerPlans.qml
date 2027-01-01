pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Controls
import Yasb
import Yasb.Bar

Button {
    id: root
    font.family: Typography.sans
    required property BarBase bar
    implicitWidth: 24
    implicitHeight: 22
    padding: 0
    hoverEnabled: true
    readonly property var mainPlans: [
        { id: "a1841308-3541-4fab-bc81-f71556f20b4a", name: "Power saver", icon: "saver" },
        { id: "381b4222-f694-41f0-9685-ff5bb260df2e", name: "Balanced", icon: "balanced" },
        { id: "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c", name: "High performance", icon: "performance" }
    ]
    readonly property int activeIndex: mainPlans.findIndex(plan => plan.id === PowerPlans.activeId)
    readonly property string activePlan: mainPlans[activeIndex]?.name
        || PowerPlans.plans.find(plan => plan.id === PowerPlans.activeId)?.name || "Unknown"
    readonly property string activeIcon: mainPlans[activeIndex]?.icon || "performance"
    Accessible.name: "Power plans. Current profile: " + activePlan
    Accessible.expanded: panel.visible
    onClicked: togglePopup()
    Component.onCompleted: if (!PowerPlans.loading) PowerPlans.refresh()

    function togglePopup() {
        if (!root.Window.window?.visible) return
        if (!panel.visible && !PowerPlans.loading) PowerPlans.refresh()
        panel.toggle()
    }

    background: Rectangle {
        radius: 11
        color: root.down ? Qt.alpha(root.bar.theme.colors.text, 0.18)
            : root.hovered || root.activeFocus ? Qt.alpha(root.bar.theme.colors.text, 0.12) : "transparent"
    }
    contentItem: Item {
        PowerProfileIcon {
            anchors.centerIn: parent
            width: 16; height: 16
            profile: root.activeIcon
            color: root.bar.theme.colors.text
        }
    }
    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        title: "Power profile"
        heading: title + ": " + root.activePlan

        Rectangle {
            width: parent.width
            height: 48
            radius: 24
            color: root.bar.theme.colors.card
            Rectangle {
                id: selection
                x: options.x + (Math.max(0, root.activeIndex) + 0.5) * options.width / root.mainPlans.length - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 40
                radius: 20
                visible: root.activeIndex >= 0
                color: root.bar.theme.colors.selected
                Behavior on x {
                    enabled: panel.visible && selection.visible
                    NumberAnimation { duration: Desktop.selectionMs; easing.type: Easing.OutQuart }
                }
            }
            Row {
                id: options
                anchors.fill: parent
                anchors.margins: 4
                Repeater {
                    model: root.mainPlans
                    delegate: Button {
                        id: option
                        font.family: Typography.sans
                        required property var modelData
                        readonly property bool selected: modelData.id === PowerPlans.activeId
                        readonly property bool available: PowerPlans.plans.some(plan => plan.id === modelData.id)
                        width: parent.width / root.mainPlans.length
                        height: parent.height
                        padding: 0
                        hoverEnabled: true
                        enabled: available && !PowerPlans.loading
                        Accessible.role: Accessible.RadioButton
                        Accessible.name: modelData.name
                        Accessible.checkable: true
                        Accessible.checked: selected
                        onClicked: PowerPlans.selectPlan(modelData.id)
                        background: Item {
                            Rectangle {
                                anchors.centerIn: parent
                                width: 40; height: 40
                                radius: 20
                                color: !option.selected && (option.hovered || option.activeFocus)
                                    ? Qt.alpha(root.bar.theme.colors.text, 0.12) : "transparent"
                                border.width: option.activeFocus ? 1 : 0
                                border.color: root.bar.theme.colors.text
                            }
                        }
                        contentItem: Item {
                            PowerProfileIcon {
                                anchors.centerIn: parent
                                width: 22; height: 22
                                profile: option.modelData.icon
                                color: Qt.alpha(root.bar.theme.colors.text, option.available ? 1 : 0.35)
                            }
                        }
                    }
                }
            }
        }
        Label {
            font.family: Typography.sans
            width: parent.width
            visible: PowerPlans.loading || PowerPlans.error !== ""
            text: PowerPlans.error || "Refreshing power plansâ€¦"
            wrapMode: Text.Wrap
            color: root.bar.theme.colors.text
        }
    }
}
