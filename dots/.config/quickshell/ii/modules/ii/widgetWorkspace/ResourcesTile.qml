pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardTile {
    id: tile
    title: "System resources"
    symbol: "memory"

    ColumnLayout {
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 103
            spacing: 7

            ResourceMetric {
                label: "CPU usage"
                unit: "%"
                symbol: "developer_board"
                reading: ResourceUsage.cpuUsage * 100
                history: ResourceUsage.cpuUsageHistory
            }
            ResourceMetric {
                label: "Memory"
                unit: "%"
                symbol: "memory"
                reading: ResourceUsage.memoryUsedPercentage * 100
                history: ResourceUsage.memoryUsageHistory
                warmAt: 70
                detail: ResourceUsage.kbToGbString(ResourceUsage.memoryUsed) + " of " + ResourceUsage.kbToGbString(ResourceUsage.memoryTotal)
            }
        }

        StyledText {
            Layout.leftMargin: 4
            text: "Temperatures and cooling"
            font.pixelSize: Appearance.font.pixelSize.smaller
            font.weight: Font.DemiBold
            color: Appearance.colors.colSubtext
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: 190
            columns: 2
            uniformCellWidths: true
            uniformCellHeights: true
            rowSpacing: 7
            columnSpacing: 7

            ResourceMetric {
                label: "CPU"
                unit: "°C"
                symbol: "thermostat"
                reading: ResourceUsage.cpuTemperature
                history: ResourceUsage.cpuTemperatureHistory
                warmAt: 60
                hotAt: 90
                accent: Appearance.m3colors.m3tertiary
            }
            ResourceMetric {
                label: "GPU"
                unit: "°C"
                symbol: "thermostat"
                reading: ResourceUsage.gpuTemperature
                history: ResourceUsage.gpuTemperatureHistory
                warmAt: 60
                hotAt: 90
                accent: Appearance.m3colors.m3tertiary
            }
            ResourceMetric {
                label: "Fan 1"
                unit: "RPM"
                symbol: "mode_fan"
                reading: ResourceUsage.fan1Rpm
                history: ResourceUsage.fan1History
                warmAt: ResourceUsage.fan1ReferenceRpm * 0.60
                hotAt: ResourceUsage.fan1ReferenceRpm
                accent: Appearance.m3colors.m3secondary
            }
            ResourceMetric {
                label: "Fan 2"
                unit: "RPM"
                symbol: "mode_fan"
                reading: ResourceUsage.fan2Rpm
                history: ResourceUsage.fan2History
                warmAt: ResourceUsage.fan2ReferenceRpm * 0.60
                hotAt: ResourceUsage.fan2ReferenceRpm
                accent: Appearance.m3colors.m3secondary
            }
        }
    }
}
