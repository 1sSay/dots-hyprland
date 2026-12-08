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

    readonly property var locale: Qt.locale("ru_RU")
    readonly property date today: DateTime.clock.date
    property int monthOffset: 0
    property int requestedOffset: 0
    property int previousOffset: 0
    property int direction: 1
    property real progress: 1

    function dateFor(offset: int): date {
        return offset === 0 ? today : new Date(today.getFullYear(), today.getMonth() + offset, 1);
    }

    function showMonth(offset: int): void {
        requestedOffset = offset;
        if (flip.running || offset === monthOffset) return;
        previousOffset = monthOffset;
        direction = offset > monthOffset ? -1 : 1;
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
        onFinished: tile.showMonth(tile.requestedOffset)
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
                        readonly property date month: tile.dateFor(modelData ? tile.previousOffset : tile.monthOffset)
                        width: parent.width
                        y: (modelData ? -tile.progress : 1 - tile.progress) * tile.direction * parent.height
                        visible: !modelData || tile.progress < 1
                        text: tile.locale.standaloneMonthName(month.getMonth(), Locale.LongFormat) + " " + month.getFullYear()
                        font.capitalization: Font.Capitalize
                        font.pixelSize: 19
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }

            DashboardAction {
                symbol: "chevron_left"
                label: "Предыдущий месяц"
                onClicked: tile.showMonth(tile.requestedOffset - 1)
            }
            DashboardAction {
                symbol: "chevron_right"
                label: "Следующий месяц"
                onClicked: tile.showMonth(tile.requestedOffset + 1)
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 7
            uniformCellWidths: true
            columnSpacing: 2

            Repeater {
                model: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
                StyledText {
                    required property string modelData
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colSubtext
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    text: modelData
                }
            }
        }

        Item {
            id: pages
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Repeater {
                model: [true, false]
                GridLayout {
                    id: monthGrid
                    required property bool modelData
                    readonly property int offset: modelData ? tile.previousOffset : tile.monthOffset
                    readonly property var days: [].concat.apply([], CalendarLayout.getCalendarLayout(tile.dateFor(offset), offset === 0))

                    width: pages.width
                    height: pages.height
                    y: (modelData ? -tile.progress : 1 - tile.progress) * tile.direction * height
                    visible: !modelData || tile.progress < 1
                    columns: 7
                    uniformCellWidths: true
                    uniformCellHeights: true
                    rowSpacing: 0
                    columnSpacing: 2

                    Repeater {
                        model: monthGrid.days
                        Item {
                            id: day
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.min(Math.max(0, day.width - 4), height)
                                height: Math.max(0, day.height - 2)
                                radius: height / 2
                                visible: day.modelData.today === 1
                                color: Appearance.colors.colPrimary
                            }
                            StyledText {
                                anchors.centerIn: parent
                                text: day.modelData.day
                                color: day.modelData.today === 1 ? Appearance.colors.colOnPrimary
                                     : day.modelData.today < 0 ? Appearance.colors.colSubtext
                                     : day.index % 7 >= 5 ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer0
                                opacity: day.modelData.today < 0 ? 0.53 : 1
                                font.pixelSize: 13
                                font.weight: day.modelData.today === 1 ? Font.DemiBold : Font.Normal
                            }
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
            text: "Сегодня · " + tile.locale.toString(tile.today, "dddd, d MMMM")
            onClicked: tile.showMonth(0)

            contentItem: StyledText {
                text: todayButton.text
                font.pixelSize: 12
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: Appearance.colors.colPrimary
                elide: Text.ElideRight
            }
        }
    }
}
