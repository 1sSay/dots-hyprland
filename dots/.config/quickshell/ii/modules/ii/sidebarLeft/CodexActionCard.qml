pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: card

    required property string actionText
    property bool expanded: false
    readonly property int separator: actionText.lastIndexOf(" — ")
    readonly property string summary: separator < 0 ? actionText : actionText.slice(0, separator)
    readonly property string status: separator < 0 ? "" : actionText.slice(separator + 3)
    readonly property bool running: status === "inProgress"
    readonly property bool failed: status === "failed" || status === "declined" || status === "interrupted" || status === "cancelled"
    readonly property string actionLabel: summary.startsWith("fileChange") ? "Правка файлов"
                                         : summary.startsWith("mcpToolCall") ? "Вызов инструмента"
                                         : summary.startsWith("webSearch") ? "Поиск в интернете" : "Команда"
    readonly property string detail: summary.replace(/^(fileChange|mcpToolCall|webSearch)(:\s*)?/, "")
    readonly property string caption: actionLabel + (detail ? " · " + detail.replace(/\s+/g, " ") : "")
    readonly property string stateLabel: running ? "Выполняется" : failed ? "Прервано или не выполнено"
                                        : status === "completed" ? "Готово" : status
    readonly property color ink: failed ? Appearance.colors.colOnErrorContainer
                                : running ? Appearance.colors.colOnTertiaryContainer : Appearance.colors.colOnSecondaryContainer

    spacing: 4

    RippleButton {
        id: actionButton
        Layout.fillWidth: true
        implicitHeight: 28
        buttonRadius: 9
        enabled: card.detail.length > 0
        colBackground: card.failed ? Appearance.colors.colErrorContainer
                       : card.running ? Appearance.colors.colTertiaryContainer : Appearance.colors.colSecondaryContainer
        colBackgroundHover: card.failed ? Appearance.colors.colErrorContainerHover
                            : card.running ? Appearance.colors.colTertiaryContainerHover : Appearance.colors.colSecondaryContainerHover
        Accessible.name: card.caption + (card.stateLabel ? ", " + card.stateLabel : "")
        onClicked: card.expanded = !card.expanded

        contentItem: RowLayout {
            spacing: 6

            MaterialSymbol {
                id: stateIcon
                text: card.running ? "progress_activity" : card.failed ? "error_outline"
                      : card.status === "completed" ? "check" : "terminal"
                iconSize: 15
                color: card.ink
                NumberAnimation on rotation {
                    running: card.running && actionButton.visible
                    from: 0
                    to: 360
                    duration: 850
                    loops: Animation.Infinite
                }
                Connections {
                    target: card
                    function onRunningChanged() {
                        if (!card.running) stateIcon.rotation = 0;
                    }
                }
            }
            StyledText {
                Layout.fillWidth: true
                text: card.caption
                textFormat: Text.PlainText
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: card.ink
                elide: Text.ElideRight
            }
            MaterialSymbol {
                visible: actionButton.enabled
                text: "expand_more"
                iconSize: 16
                color: card.ink
                rotation: card.expanded ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            }
        }

        StyledToolTip { text: card.stateLabel }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(150, actionDetail.implicitHeight + 10) * opacity
        opacity: card.expanded ? 1 : 0
        visible: opacity > 0
        clip: true
        radius: 9
        color: Appearance.colors.colLayer1
        Behavior on opacity { NumberAnimation { duration: 175; easing.type: Easing.OutCubic } }

        ScrollView {
            anchors.fill: parent
            anchors.margins: 5
            contentWidth: availableWidth
            clip: true

            StyledTextArea {
                id: actionDetail
                text: card.detail
                textFormat: TextEdit.PlainText
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.Wrap
                font.family: Appearance.font.family.monospace
                font.pixelSize: 11
                background: null
            }
        }
    }
}
