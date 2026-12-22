pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import "../../settings"

Button {
    id: root
    required property BarBase bar
    readonly property int layoutRowHeight: 32

    implicitWidth: 24
    implicitHeight: 22
    padding: 0
    hoverEnabled: true
    Accessible.name: ["Keyboard layouts", keyboard.language.full_name, keyboard.capsLock ? "Caps Lock on" : ""]
        .filter(Boolean).join(", ")
    Accessible.expanded: panel.visible
    onClicked: togglePopup()

    function togglePopup() {
        if (!root.Window.window?.visible) return
        if (!panel.visible) {
            // Keep the current app as the target when the popup takes focus.
            keyboard.rememberWindow()
            keyboard.refresh()
        }
        panel.toggle()
    }

    function openSettings() {
        if (Qt.openUrlExternally("ms-settings:regionlanguage")) panel.close()
    }

    KeyboardLanguage { id: keyboard }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu) {
            root.openSettings()
            event.accepted = true
        }
    }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.openSettings()
    }
    background: Rectangle {
        radius: height / 2
        color: root.down ? Qt.alpha(Caelestia.text, 0.18)
            : root.hovered || root.visualFocus ? Qt.alpha(Caelestia.text, 0.12) : "transparent"
    }
    contentItem: MaterialIcon {
        text: Symbols.keyboard
        font.pixelSize: 16
        color: keyboard.capsLock ? Caelestia.tertiary : Caelestia.text
    }

    StatusPanel {
        id: panel
        ownerBar: root.bar
        anchor: root
        dockToBottom: false
        title: "Keyboard Layouts"
        heading: ""
        width: 368

        LayoutText {
            width: parent.width
            text: panel.title
            font.weight: Font.DemiBold
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Caelestia.divider
        }
        ListView {
            id: layouts
            width: parent.width
            height: Math.min(count, 6) * root.layoutRowHeight
            visible: count > 0
            model: keyboard.layouts
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}

            delegate: Button {
                id: entry
                required property int index
                required property var modelData
                readonly property bool selected: modelData.current ?? false
                readonly property string layoutName: modelData.name || modelData.layout || "Keyboard layout"
                readonly property bool showVariant: !!modelData.layout && modelData.layout !== layoutName
                    && keyboard.layouts.some(other => other.id !== modelData.id && other.name === modelData.name)

                width: layouts.width - (layouts.contentHeight > layouts.height ? 6 : 0)
                height: root.layoutRowHeight
                padding: 0
                rightPadding: 6
                hoverEnabled: true
                text: (modelData.code ? modelData.code + " - " : "") + layoutName
                    + (showVariant ? " · " + modelData.layout : "")
                Accessible.role: Accessible.RadioButton
                Accessible.checkable: true
                Accessible.checked: selected
                Accessible.description: !showVariant && modelData.layout !== layoutName ? modelData.layout || "" : ""
                onClicked: {
                    panel.close()
                    keyboard.activate(modelData.id)
                }
                onActiveFocusChanged: if (activeFocus) layouts.positionViewAtIndex(index, ListView.Contain)

                background: Rectangle {
                    radius: 8
                    color: entry.hovered ? Caelestia.high : "transparent"
                    border.width: entry.visualFocus ? 1 : 0
                    border.color: Caelestia.primary
                }
                contentItem: RowLayout {
                    spacing: 8
                    MaterialIcon {
                        text: Symbols.keyboard
                        font.pixelSize: 16
                        color: entry.selected ? Caelestia.text : Caelestia.muted
                    }
                    LayoutText {
                        Layout.fillWidth: true
                        text: entry.text
                        font.weight: entry.selected ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
        LayoutText {
            width: parent.width
            visible: layouts.count === 0
            text: "No keyboard layouts"
            color: Caelestia.muted
        }
    }

    component LayoutText: Text {
        textFormat: Text.PlainText
        elide: Text.ElideRight
        font.family: Typography.sans
        font.variableAxes: Typography.sansAxes
        font.pixelSize: 14
        color: Caelestia.text
    }
}
