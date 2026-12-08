pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

DashboardTile {
    id: tile
    title: "Ресурсы"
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
                label: "Нагрузка CPU"
                unit: "%"
                symbol: "developer_board"
                reading: ResourceUsage.cpuUsage * 100
                history: ResourceUsage.cpuUsageHistory
            }
            ResourceMetric {
                label: "Оперативная память"
                unit: "%"
                symbol: "memory"
                reading: ResourceUsage.memoryUsedPercentage * 100
                history: ResourceUsage.memoryUsageHistory
                detail: ResourceUsage.kbToGbString(ResourceUsage.memoryUsed) + " из " + ResourceUsage.kbToGbString(ResourceUsage.memoryTotal)
            }
        }

        StyledText {
            Layout.leftMargin: 4
            text: "Температуры и охлаждение"
            font.pixelSize: 12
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
                label: "Процессор"
                unit: "°C"
                symbol: "thermostat"
                reading: ResourceUsage.cpuTemperature
                history: ResourceUsage.cpuTemperatureHistory
                accent: Appearance.m3colors.m3tertiary
            }
            ResourceMetric {
                label: "Видеокарта"
                unit: "°C"
                symbol: "thermostat"
                reading: ResourceUsage.gpuTemperature
                history: ResourceUsage.gpuTemperatureHistory
                accent: Appearance.m3colors.m3tertiary
            }
            ResourceMetric {
                label: "Вентилятор 1"
                unit: "об/мин"
                symbol: "mode_fan"
                reading: ResourceUsage.fan1Rpm
                history: ResourceUsage.fan1History
                accent: Appearance.m3colors.m3secondary
            }
            ResourceMetric {
                label: "Вентилятор 2"
                unit: "об/мин"
                symbol: "mode_fan"
                reading: ResourceUsage.fan2Rpm
                history: ResourceUsage.fan2History
                accent: Appearance.m3colors.m3secondary
            }
        }
    }
}
