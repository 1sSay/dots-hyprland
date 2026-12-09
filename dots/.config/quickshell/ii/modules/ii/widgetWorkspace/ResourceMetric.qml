pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

Rectangle {
    id: metric
    required property string label
    required property string unit
    required property string symbol
    required property var reading
    required property list<real> history
    property string detail: ""
    property color accent: Appearance.colors.colPrimary
    property real warmAt: 55
    property real hotAt: 95
    readonly property real intensity: Math.max(0, Math.min(1, (displayedReading - warmAt) / (hotAt - warmAt)))
    readonly property color indicatorColor: ColorUtils.mix(Appearance.colors.colError, accent, intensity)
    property real displayedReading: reading ?? 0
    Behavior on displayedReading { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 60
    radius: Appearance.rounding.small
    color: ColorUtils.mix(Appearance.colors.colErrorContainer, Appearance.colors.colLayer1, intensity * 0.30)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 3

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            MaterialSymbol {
                text: metric.symbol
                iconSize: 17
                color: metric.indicatorColor
            }
            StyledText {
                Layout.fillWidth: true
                text: metric.label
                color: Appearance.colors.colOnLayer1
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            StyledText {
                text: metric.reading === null ? "—" : Math.round(metric.displayedReading)
                color: metric.indicatorColor
                font.pixelSize: Appearance.font.pixelSize.larger
                font.weight: Font.DemiBold
            }
            StyledText {
                visible: metric.reading !== null
                text: metric.unit
                font.pixelSize: Appearance.font.pixelSize.smallest
                color: Appearance.colors.colSubtext
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 12
            visible: metric.reading !== null

            Repeater {
                model: [0.35, 0.7]
                Rectangle {
                    required property real modelData
                    y: parent.height * modelData
                    width: parent.width
                    height: 1
                    color: Appearance.colors.colLayer2
                }
            }

            Graph {
                anchors.fill: parent
                values: metric.history
                points: 30
                alignment: Graph.Alignment.Right
                color: metric.indicatorColor
                fillOpacity: 0.19
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: metric.reading === null
            visible: text.length > 0
            text: metric.reading === null ? "Sensor unavailable" : metric.detail
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.smaller
            elide: Text.ElideRight
        }
    }
}
