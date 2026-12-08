pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "../sidebarRight/calendar/calendar_layout.js" as CalendarLayout

DashboardTile {
    id: tile
    title: "Календарь"
    symbol: "calendar_month"

    property int monthOffset: 0
    readonly property var locale: Qt.locale("ru_RU")
    readonly property date today: DateTime.clock.date
    readonly property date month: monthOffset === 0 ? today : new Date(today.getFullYear(), today.getMonth() + monthOffset, 1)
    readonly property var days: [].concat.apply([], CalendarLayout.getCalendarLayout(month, monthOffset === 0))

    ColumnLayout {
        anchors.fill: parent
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 2
            Layout.bottomMargin: 4
            spacing: 5

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: tile.locale.standaloneMonthName(tile.month.getMonth(), Locale.LongFormat) + " " + tile.month.getFullYear()
                    font.capitalization: Font.Capitalize
                    font.pixelSize: 19
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    text: tile.locale.toString(tile.today, "dddd, d MMMM")
                    color: Appearance.colors.colSubtext
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }
            }

            DashboardAction {
                symbol: "today"
                label: "Текущий месяц"
                visible: tile.monthOffset !== 0
                onClicked: tile.monthOffset = 0
            }
            DashboardAction {
                symbol: "chevron_left"
                label: "Предыдущий месяц"
                onClicked: tile.monthOffset--
            }
            DashboardAction {
                symbol: "chevron_right"
                label: "Следующий месяц"
                onClicked: tile.monthOffset++
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 7
            uniformCellWidths: true
            uniformCellHeights: true
            rowSpacing: 0
            columnSpacing: 2

            Repeater {
                model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                StyledText {
                    required property string modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: Appearance.colors.colSubtext
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    text: modelData
                }
            }

            Repeater {
                model: tile.days
                Item {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 4, height)
                        height: Math.max(0, parent.height - 2)
                        radius: height / 2
                        color: parent.modelData.today === 1 ? Appearance.colors.colPrimary : "transparent"
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }
                    StyledText {
                        anchors.centerIn: parent
                        text: parent.modelData.day
                        color: parent.modelData.today === 1 ? Appearance.colors.colOnPrimary
                             : parent.modelData.today < 0 ? Appearance.colors.colSubtext
                             : parent.index % 7 >= 5 ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer0
                        opacity: parent.modelData.today < 0 ? 0.53 : 1
                        font.pixelSize: 13
                        font.weight: parent.modelData.today === 1 ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }
}
