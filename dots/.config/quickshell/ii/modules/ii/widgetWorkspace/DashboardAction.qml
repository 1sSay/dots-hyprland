pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets

RippleButton {
    id: root
    required property string symbol
    required property string label
    property int iconSize: 19

    implicitWidth: 34
    implicitHeight: 34
    buttonRadius: height / 2
    colBackground: Appearance.colors.colLayer1
    colBackgroundToggled: Appearance.colors.colSecondaryContainer
    colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
    Accessible.name: label

    contentItem: MaterialSymbol {
        text: root.symbol
        iconSize: root.iconSize
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
    }

    StyledToolTip { text: root.label }
}
