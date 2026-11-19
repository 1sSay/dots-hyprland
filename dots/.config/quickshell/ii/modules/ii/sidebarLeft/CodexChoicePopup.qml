pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Popup {
    id: picker
    property real maxWidth: 330
    property real maxHeight: 400
    property var choices: []
    property string currentValue: ""
    signal chosen(string value)
    width: Math.min(330, picker.maxWidth)
    height: Math.min(choicesList.contentHeight + 16, picker.maxHeight)
    y: -height - 8
    padding: 8
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    background: Rectangle {
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer2Base
        border.width: 1
        border.color: Appearance.colors.colSecondaryContainer
    }
    contentItem: StyledListView {
        id: choicesList
        spacing: 3
        clip: true
        model: picker.choices
        delegate: RippleButton {
            id: choice
            required property var modelData
            width: choicesList.width
            implicitHeight: 40
            horizontalPadding: 10
            buttonRadius: Appearance.rounding.small
            toggled: modelData.value === picker.currentValue
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            onClicked: { picker.chosen(modelData.value); picker.close(); }
            contentItem: RowLayout {
                StyledText {
                    Layout.fillWidth: true
                    text: choice.modelData.label
                    elide: Text.ElideRight
                    color: Appearance.m3colors.m3onSurface
                }
                MaterialSymbol {
                    visible: choice.toggled
                    text: "check"
                    iconSize: 18
                    color: Appearance.m3colors.m3onSecondaryContainer
                }
            }
            StyledToolTip { text: choice.modelData.description ?? ""; extraVisibleCondition: text.length > 0 }
        }
    }
}

