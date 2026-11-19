pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RippleButton {
    id: control
    property string label: ""
    property string materialIcon: ""
    property string tooltip: ""
    property bool dropdown: false
    implicitHeight: 30
    implicitWidth: controlContent.implicitWidth + 16
    buttonRadius: Appearance.rounding.small
    colBackground: Appearance.colors.colLayer2
    colBackgroundHover: Appearance.colors.colLayer2Hover
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    contentItem: RowLayout {
        id: controlContent
        spacing: 5
        MaterialSymbol {
            visible: control.materialIcon.length > 0
            text: control.materialIcon
            iconSize: 18
            color: Appearance.m3colors.m3onSurfaceVariant
        }
        StyledText {
            visible: control.label.length > 0
            text: control.label
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.m3colors.m3onSurface
        }
        MaterialSymbol {
            visible: control.dropdown
            text: "expand_more"
            iconSize: 16
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
    StyledToolTip { text: control.tooltip; extraVisibleCondition: control.tooltip.length > 0 }
}

