pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

Rectangle {
    id: root

    required property string title
    required property string symbol
    default property alias tileContent: content.data

    radius: Appearance.rounding.windowRounding
    color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.07)
    border.color: Appearance.colors.colLayer0Border
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 3
            spacing: 8

            Rectangle {
                implicitWidth: 29
                implicitHeight: 29
                radius: Appearance.rounding.verysmall
                color: Appearance.colors.colSecondaryContainer

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.symbol
                    color: Appearance.m3colors.m3onSecondaryContainer
                    iconSize: 17
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: root.title
                color: Appearance.colors.colOnLayer0
                font.pixelSize: Appearance.font.pixelSize.small
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }

        Item {
            id: content
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
        }
    }
}
