pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.services

RowLayout {
    id: root
    property bool showDate: Config.options.bar.verbose

    spacing: 9

    MaterialSymbol {
        text: "schedule"
        iconSize: Appearance.font.pixelSize.large
        color: Appearance.colors.colPrimary
    }

    ColumnLayout {
        Layout.minimumWidth: root.showDate ? 74 : 52
        spacing: 0

        StyledText {
            text: DateTime.time
            font.family: Appearance.font.family.numbers
            font.variableAxes: ({})
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: Font.DemiBold
            color: Appearance.colors.colOnLayer0
        }

        StyledText {
            visible: root.showDate
            text: DateTime.longDate
            font.pixelSize: Appearance.font.pixelSize.smallest
            color: Appearance.colors.colOnLayer1
        }
    }
}
