pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

DashboardTile {
    id: tile
    title: "Calendar"
    symbol: "calendar_month"

    readonly property var locale: Qt.locale(Config.options.calendar.locale)
    readonly property date today: DateTime.clock.date
    property int monthOffset: 0
    property int requestedOffset: 0
    property int previousOffset: 0
    property real progress: 1

    readonly property int previousDay: weekStart(previousOffset)
    readonly property int currentDay: weekStart(monthOffset)
    readonly property int todayNumber: dayNumber(today)

    function monthDate(offset: int): date {
        return new Date(today.getFullYear(), today.getMonth() + offset, 1);
    }

    // Use whole civil days so weeks remain seven days across clock changes.
    function dayNumber(date: date): int {
        return Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000;
    }

    function weekStart(offset: int): int {
        const first = monthDate(offset);
        return dayNumber(first) - (first.getDay() + 6) % 7;
    }

    function showMonth(offset: int): void {
        requestedOffset = offset;
        if (flip.running || offset === monthOffset) return;
        previousOffset = monthOffset;
        monthOffset = offset;
        progress = 0;
        flip.start();
    }

    NumberAnimation {
        id: flip
        target: tile
        property: "progress"
        to: 1
        duration: 270
        easing.type: Easing.InOutCubic
        onFinished: {
            tile.previousOffset = tile.monthOffset;
            tile.showMonth(tile.requestedOffset);
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 2
            spacing: 5

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 29
                clip: true

                Repeater {
                    model: [true, false]
                    StyledText {
                        required property bool modelData
                        readonly property date month: tile.monthDate(modelData ? tile.previousOffset : tile.monthOffset)
                        width: parent.width
                        y: (modelData ? -tile.progress : 1 - tile.progress) * (tile.monthOffset > tile.previousOffset ? 1 : -1) * parent.height
                        visible: !modelData || tile.progress < 1
                        text: tile.locale.standaloneMonthName(month.getMonth(), Locale.LongFormat) + " " + month.getFullYear()
                        font.capitalization: Font.Capitalize
                        font.pixelSize: Appearance.font.pixelSize.larger
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }

            DashboardAction {
                symbol: "chevron_left"
                label: "Previous month"
                onClicked: tile.showMonth(tile.requestedOffset - 1)
            }
            DashboardAction {
                symbol: "chevron_right"
                label: "Next month"
                onClicked: tile.showMonth(tile.requestedOffset + 1)
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            uniformCellWidths: true
            columnSpacing: 2

            Repeater {
                model: 7
                StyledText {
                    required property int index
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.DemiBold
                    text: tile.locale.dayName(index + 1, Locale.ShortFormat)
                }
            }
        }

        Item {
            id: pages
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Item {
                id: dates
                readonly property real rowHeight: pages.height / 6
                readonly property real columnWidth: (width + 2) / 7
                readonly property real firstVisibleDay: tile.previousDay + (tile.currentDay - tile.previousDay) * tile.progress
                readonly property int firstDay: Math.floor((firstVisibleDay - tile.currentDay) / 7) * 7 + tile.currentDay
                readonly property int previousMonth: tile.today.getFullYear() * 12 + tile.today.getMonth() + tile.previousOffset
                readonly property int currentMonth: tile.today.getFullYear() * 12 + tile.today.getMonth() + tile.monthOffset

                width: pages.width
                height: rowHeight * 7
                y: (firstDay - firstVisibleDay) / 7 * rowHeight

                Repeater {
                    model: 49
                    Item {
                        id: day
                        required property int index
                        readonly property int number: dates.firstDay + index
                        readonly property var date: new Date(number * 86400000)
                        readonly property int month: date.getUTCFullYear() * 12 + date.getUTCMonth()
                        readonly property bool isToday: number === tile.todayNumber
                        readonly property bool weekend: index % 7 >= 5
                        readonly property real emphasis: (month === dates.previousMonth ? 1 - tile.progress : 0)
                                                       + (month === dates.currentMonth ? tile.progress : 0)
                        x: (index % 7) * dates.columnWidth
                        y: Math.floor(index / 7) * dates.rowHeight
                        width: dates.columnWidth - 2
                        height: dates.rowHeight

                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(Math.max(0, day.width - 4), height)
                            height: Math.max(0, day.height - 2)
                            radius: height / 2
                            visible: day.isToday
                            color: Appearance.colors.colPrimary
                        }
                        StyledText {
                            anchors.centerIn: parent
                            text: day.date.getUTCDate()
                            color: day.isToday ? Appearance.colors.colOnPrimary : ColorUtils.mix(
                                day.weekend ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer0,
                                Appearance.colors.colSubtext, day.emphasis)
                            opacity: day.isToday ? 1 : 0.53 + 0.47 * day.emphasis
                            font.pixelSize: Appearance.font.pixelSize.smallie
                            font.weight: day.isToday ? Font.DemiBold : Font.Normal
                        }
                    }
                }
            }
        }

        RippleButton {
            id: todayButton
            Layout.fillWidth: true
            Layout.preferredHeight: 30
            buttonRadius: height / 2
            colBackground: Appearance.colors.colLayer1
            text: "Today · " + tile.locale.toString(tile.today, "dddd, d MMMM")
            onClicked: tile.showMonth(0)

            contentItem: StyledText {
                text: todayButton.text
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Appearance.colors.colPrimary
                elide: Text.ElideRight
            }
        }
    }
}
