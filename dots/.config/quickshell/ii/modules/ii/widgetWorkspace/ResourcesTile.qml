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

    function temperature(value): string {
        return value === null ? "—" : Math.round(value) + " °C";
    }

    function fanSpeed(value, reference): string {
        return value === null ? "—" : value + " / " + reference;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 7

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 7

            ResourceHistory {
                name: "CPU"
                value: Math.round(ResourceUsage.cpuUsage * 100) + "%"
                detail: "Температура " + tile.temperature(ResourceUsage.cpuTemperature)
                samples: ResourceUsage.cpuUsageHistory
            }

            ResourceHistory {
                name: "ОЗУ"
                value: Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
                detail: ResourceUsage.kbToGbString(ResourceUsage.memoryUsed) + " из "
                      + ResourceUsage.kbToGbString(ResourceUsage.memoryTotal) + " · Свободно "
                      + ResourceUsage.kbToGbString(ResourceUsage.memoryFree)
                samples: ResourceUsage.memoryUsageHistory
            }

            ResourceHistory {
                name: "Swap"
                visible: ResourceUsage.swapTotal > 0
                value: ResourceUsage.swapTotal > 0 ? Math.round(ResourceUsage.swapUsedPercentage * 100) + "%" : "—"
                detail: ResourceUsage.swapTotal > 0
                    ? ResourceUsage.kbToGbString(ResourceUsage.swapUsed) + " из "
                        + ResourceUsage.kbToGbString(ResourceUsage.swapTotal) + " · Свободно "
                        + ResourceUsage.kbToGbString(ResourceUsage.swapFree)
                    : "Не настроен"
                samples: ResourceUsage.swapUsageHistory
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: cooling.implicitHeight + 10
            radius: 11
            color: Appearance.colors.colLayer1

            ColumnLayout {
                id: cooling
                anchors {
                    left: parent.left
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                    leftMargin: 9
                    rightMargin: 9
                }
                spacing: 3

                StatLine {
                    visible: ResourceUsage.swapTotal <= 0
                    label: "Swap"
                    value: "Не настроен"
                }
                StatLine {
                    label: "Температура GPU"
                    value: tile.temperature(ResourceUsage.gpuTemperature)
                }
                StatLine {
                    label: "Кулеры · об/мин"
                    value: tile.fanSpeed(ResourceUsage.fan1Rpm, ResourceUsage.fan1ReferenceRpm)
                         + "  ·  " + tile.fanSpeed(ResourceUsage.fan2Rpm, ResourceUsage.fan2ReferenceRpm)
                }
            }
        }
    }

    component StatLine: RowLayout {
        id: stat
        required property string label
        required property string value

        Layout.fillWidth: true
        spacing: 6

        StyledText {
            Layout.fillWidth: true
            color: Appearance.colors.colSubtext
            text: stat.label
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        StyledText {
            color: Appearance.colors.colOnLayer1
            text: stat.value
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    component ResourceHistory: Rectangle {
        id: metric
        required property string name
        required property string value
        required property string detail
        required property list<real> samples

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 63
        radius: 11
        color: Appearance.colors.colLayer1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 3

            StatLine {
                label: metric.name
                value: metric.value
            }

            Graph {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 12
                values: metric.samples
                points: ResourceUsage.historyLength
                alignment: Graph.Alignment.Right
                fillOpacity: 0.14
            }

            StyledText {
                Layout.fillWidth: true
                text: metric.detail
                color: Appearance.colors.colSubtext
                font.pixelSize: 11
                elide: Text.ElideRight
            }
        }
    }
}
