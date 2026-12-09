pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardTile {
    id: tile
    title: "Notifications"
    symbol: "notifications"
    required property Item dialogParent
    required property bool dashboardOpen
    property bool archiveOpen: false
    readonly property bool dialogOpen: archiveDialog.active

    onDashboardOpenChanged: if (!dashboardOpen) archiveOpen = false

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            StyledText {
                Layout.fillWidth: true
                text: "Current · " + Notifications.list.length
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.DemiBold
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
            }
            RippleButton {
                id: archiveButton
                text: "Archive · " + Notifications.archive.length
                implicitWidth: archiveLabel.implicitWidth + 18
                implicitHeight: 34
                buttonRadius: 10
                colBackground: Appearance.colors.colLayer1
                Accessible.name: text
                onClicked: tile.archiveOpen = true

                contentItem: StyledText {
                    id: archiveLabel
                    text: archiveButton.text
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            DashboardAction {
                symbol: Notifications.silent ? "notifications_paused" : "notifications"
                label: Notifications.silent ? "Turn off Do Not Disturb" : "Turn on Do Not Disturb"
                toggled: Notifications.silent
                onClicked: Notifications.silent = !Notifications.silent
            }
            DashboardAction {
                symbol: "move_to_inbox"
                label: "Archive current notifications"
                enabled: Notifications.list.length > 0
                onClicked: Notifications.discardAllNotifications()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            NotificationListView {
                anchors.fill: parent
                clip: true
                popup: false
            }

            PagePlaceholder {
                shown: Notifications.list.length === 0
                icon: "notifications_none"
                title: "No new notifications"
            }
        }
    }

    WindowDialogLoader {
        id: archiveDialog
        parent: tile.dialogParent
        z: 10
        shown: tile.archiveOpen
        onDismissed: tile.archiveOpen = false

        sourceComponent: WindowDialog {
            backgroundWidth: Math.min(width - 16, 510)
            backgroundHeight: Math.min(height - 16, 550)

            RowLayout {
                Layout.fillWidth: true

                WindowDialogTitle {
                    Layout.fillWidth: true
                    text: "Notification archive"
                }
                DashboardAction {
                    symbol: "close"
                    label: "Close"
                    onClicked: tile.archiveOpen = false
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: archiveView
                    anchors.fill: parent
                    clip: true
                    spacing: 5
                    model: Notifications.archive
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        width: Math.max(0, ListView.view.width - 6)
                        height: archiveText.implicitHeight + 18
                        radius: Appearance.rounding.small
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
                                    text: entry.modelData.appName || "System"
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: Appearance.colors.colPrimary
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    font.weight: Font.DemiBold
                                }
                                StyledText {
                                    text: Qt.formatDateTime(new Date(entry.modelData.time), "dd.MM.yy · hh:mm")
                                    color: Appearance.colors.colSubtext
                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                }
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: !!text
                                text: entry.modelData.summary || ""
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                font.pixelSize: Appearance.font.pixelSize.smallie
                                font.weight: Font.DemiBold
                            }
                            StyledText {
                                Layout.fillWidth: true
                                visible: !!text
                                text: (entry.modelData.body || "").replace(/<br\s*\/?\s*>/gi, "\n").replace(/<\/?(?:b|i|u|a|img)\b[^>]*>/gi, "")
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                color: Appearance.colors.colSubtext
                                font.pixelSize: Appearance.font.pixelSize.smaller
                            }
                        }
                    }
                }

                PagePlaceholder {
                    shown: Notifications.archive.length === 0
                    icon: "archive"
                    title: "No archived notifications"
                }
            }
        }
    }
}
