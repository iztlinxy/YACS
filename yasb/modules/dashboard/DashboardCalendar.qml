pragma ComponentBehavior: Bound

import QtQuick
import "../../settings"
import QtQuick.Controls

Rectangle {
    id: root
    required property date today
    property int offset: 0
    readonly property var locale: Qt.locale(Desktop.localeName)
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property string month: locale.standaloneMonthName(first.getMonth())
    width: 347; height: 278
    radius: 26
    color: Caelestia.card

    DashboardButton {
        x: 16; y: 16
        glyph: Symbols.chevron_left; size: 18
        text: "Previous month"
        onClicked: root.offset--
    }
    DashboardButton {
        x: 52; y: 16
        width: parent.width - 104
        text: root.month + " " + root.first.getFullYear()
        Accessible.name: text + ". Return to the current month"
        size: 17
        onClicked: root.offset = 0
    }
    DashboardButton {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 16
        glyph: Symbols.chevron_right; size: 18
        text: "Next month"
        onClicked: root.offset++
    }
    DayOfWeekRow {
        x: 13; y: 52
        width: 321; height: 30
        locale: root.locale
        spacing: 0
        padding: 0
        delegate: UiText {
            required property string shortName
            text: shortName
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 15
            font.weight: Font.Medium
            color: Caelestia.text
        }
    }
    MonthGrid {
        x: 13; y: 86
        width: 321; height: 177
        locale: root.locale
        month: root.first.getMonth()
        year: root.first.getFullYear()
        spacing: 0
        padding: 0
        delegate: Item {
            id: day
            required property var model
            readonly property bool current: model.date.toDateString() === root.today.toDateString()
            Canvas {
                anchors.centerIn: parent
                width: 34; height: 34
                visible: day.current
                onVisibleChanged: if (visible) requestPaint()
                readonly property color accent: Caelestia.primary
                onAccentChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.reset()
                    ctx.beginPath()
                    for (let i = 0; i <= 96; i++) {
                        const angle = i * Math.PI / 48
                        const r = 15.6 + Math.cos(8 * angle) * 1.1
                        ctx.lineTo(17 + r * Math.cos(angle), 17 + r * Math.sin(angle))
                    }
                    ctx.fillStyle = Caelestia.primary
                    ctx.fill()
                }
            }
            UiText {
                anchors.centerIn: parent
                text: day.model.day
                color: day.current ? Caelestia.primaryInk : day.model.month === root.first.getMonth() ? Caelestia.text : Caelestia.outline
                font.pixelSize: 14
                font.weight: day.current ? Font.Bold : Font.Normal
            }
        }
    }
}
