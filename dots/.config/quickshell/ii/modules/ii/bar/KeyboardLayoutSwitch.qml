pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Button {
    id: root

    readonly property var layouts: HyprlandXkb.layoutCodes
    readonly property int activeIndex: HyprlandXkb.currentLayoutIndex
    readonly property int segmentWidth: layouts.length === 2 ? 30 : 34

    function label(code: string): string {
        if (code === "us" || code === "gb")
            return "EN";
        return code.slice(0, 3).toUpperCase();
    }

    padding: 3
    hoverEnabled: true
    enabled: layouts.length > 1 && activeIndex >= 0
    visible: layouts.length > 0
    implicitWidth: (layouts.length === 2 ? 2 : 1) * segmentWidth + leftPadding + rightPadding
    implicitHeight: 30
    Accessible.name: Translation.tr("Keyboard layout") + ": " + HyprlandXkb.currentLayoutName
    onClicked: HyprlandXkb.cycleLayout()

    background: Rectangle {
        color: root.hovered ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer1
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        radius: Appearance.rounding.small
    }

    contentItem: Item {
        Rectangle {
            x: root.layouts.length === 2 ? Math.max(0, root.activeIndex) * root.segmentWidth : 0
            width: root.segmentWidth
            height: parent.height
            radius: Appearance.rounding.verysmall
            color: Appearance.colors.colPrimary
            visible: root.activeIndex >= 0

            Behavior on x {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
        }

        Row {
            Repeater {
                model: root.layouts.length === 2 ? root.layouts : [root.layouts[root.activeIndex] || root.layouts[0] || ""]
                delegate: StyledText {
                    required property string modelData
                    required property int index

                    width: root.segmentWidth
                    height: root.availableHeight
                    horizontalAlignment: Text.AlignHCenter
                    text: root.label(modelData)
                    color: root.activeIndex >= 0 && (index === root.activeIndex || root.layouts.length !== 2)
                        ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    HoverHandler { cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
