pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: picker
    property real maxWidth: 330
    property real maxHeight: 400

    width: Math.min(330, picker.maxWidth)
    height: Math.min(options.implicitHeight + topPadding + bottomPadding, picker.maxHeight)
    y: -height - 8
    padding: 12
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 160; easing.type: Easing.OutCubic }
        NumberAnimation { property: "scale"; from: 0.96; to: 1; duration: 160; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; to: 0; duration: 120; easing.type: Easing.InCubic }
        NumberAnimation { property: "scale"; to: 0.96; duration: 120; easing.type: Easing.InCubic }
    }
    transformOrigin: Item.BottomLeft

    background: Rectangle {
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer2Base
        border.width: 1
        border.color: Appearance.colors.colSecondaryContainer
    }

    contentItem: ScrollView {
        id: scroll
        clip: true
        contentWidth: availableWidth
        contentHeight: options.implicitHeight

        ColumnLayout {
            id: options
            width: scroll.availableWidth
            spacing: 8

            StyledText {
                text: Translation.tr("Model")
                color: Appearance.colors.colSubtext
            }
            Flow {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: Codex.models
                    delegate: CodexControlButton {
                        required property var modelData
                        label: modelData.sidebarLabel
                        tooltip: modelData.description ?? ""
                        toggled: modelData.model === Codex.model
                        onClicked: Codex.selectModel(modelData.model)
                    }
                }
            }
            StyledText {
                Layout.topMargin: 4
                text: Translation.tr("Reasoning effort")
                color: Appearance.colors.colSubtext
            }
            Flow {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: Codex.efforts
                    delegate: CodexControlButton {
                        required property var modelData
                        label: modelData.reasoningEffort
                        tooltip: modelData.description ?? ""
                        toggled: modelData.reasoningEffort === Codex.effort
                        onClicked: Codex.effort = modelData.reasoningEffort
                    }
                }
            }
        }
    }
}
