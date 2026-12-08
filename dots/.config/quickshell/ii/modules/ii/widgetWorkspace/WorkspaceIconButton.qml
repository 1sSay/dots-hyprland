pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets

RippleButton {
    id: root
    required property string symbol
    required property string label

    implicitWidth: 34
    implicitHeight: 34
    padding: 0
    buttonRadius: 9
    colBackground: Appearance.colors.colLayer1
    colBackgroundToggled: Appearance.colors.colSecondaryContainer

    contentItem: MaterialSymbol {
        text: root.symbol
        iconSize: 19
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        color: root.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
    }

    StyledToolTip { text: root.label }
}
