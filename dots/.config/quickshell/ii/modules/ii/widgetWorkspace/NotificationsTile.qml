pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardTile {
    id: tile
    title: "Уведомления"
    symbol: "notifications"
    property bool showingArchive: false

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            FilterButton {
                label: "Текущие"
                count: Notifications.list.length
                toggled: !tile.showingArchive
                onClicked: tile.showingArchive = false
            }
            FilterButton {
                label: "Архив"
                count: Notifications.archive.length
                toggled: tile.showingArchive
                onClicked: tile.showingArchive = true
            }
            DashboardAction {
                symbol: Notifications.silent ? "notifications_paused" : "notifications"
                label: Notifications.silent ? "Выключить режим «Не беспокоить»" : "Включить режим «Не беспокоить»"
                toggled: Notifications.silent
                onClicked: Notifications.silent = !Notifications.silent
            }
            DashboardAction {
                symbol: "move_to_inbox"
                label: "Перенести текущие в архив"
                visible: !tile.showingArchive
                enabled: Notifications.list.length > 0
                onClicked: Notifications.discardAllNotifications()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            NotificationListView {
                anchors.fill: parent
                visible: !tile.showingArchive
                clip: true
                popup: false
            }

            ListView {
                id: archiveView
                anchors.fill: parent
                visible: tile.showingArchive
                clip: true
                spacing: 5
                model: visible ? Notifications.archive : []
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    width: Math.max(0, ListView.view.width - 6)
                    height: archiveText.implicitHeight + 18
                    radius: 11
                    color: Appearance.colors.colLayer1

                    ColumnLayout {
                        id: archiveText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 9
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            StyledText {
                                Layout.fillWidth: true
                                text: entry.modelData.appName || "Система"
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Appearance.colors.colPrimary
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                            StyledText {
                                text: Qt.formatDateTime(new Date(entry.modelData.time), "dd.MM.yy · hh:mm")
                                color: Appearance.colors.colSubtext
                                font.pixelSize: 10
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: !!text
                            text: entry.modelData.summary || ""
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: !!text
                            text: (entry.modelData.body || "").replace(/<br\s*\/?\s*>/gi, "\n").replace(/<\/?(?:b|i|u|a|img)\b[^>]*>/gi, "")
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            color: Appearance.colors.colSubtext
                            font.pixelSize: 12
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 7
                visible: tile.showingArchive ? Notifications.archive.length === 0 : Notifications.list.length === 0

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: tile.showingArchive ? "archive" : "notifications_none"
                    iconSize: 28
                    color: Appearance.colors.colPrimary
                }
                StyledText {
                    text: tile.showingArchive ? "Архив пока пуст" : "Нет новых уведомлений"
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }

    component FilterButton: RippleButton {
        id: filter
        required property int count
        required property string label
        Layout.fillWidth: true
        implicitHeight: 34
        buttonRadius: 10
        colBackground: Appearance.colors.colLayer1
        colBackgroundToggled: Appearance.colors.colSecondaryContainer
        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
        Accessible.name: label

        contentItem: StyledText {
            text: filter.label + " · " + filter.count
            font.pixelSize: 12
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: filter.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
        }
    }
}
