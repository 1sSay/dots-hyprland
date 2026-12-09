pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import "../../common/functions/WorkspaceSlots.js" as WorkspaceSlots

Item {
    id: root

    readonly property ShellScreen screen: root.QsWindow.window?.screen ?? null
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property bool widgetWorkspace: monitor?.activeWorkspace?.id === WorkspaceSlots.widgetWorkspaceId
    readonly property bool compact: width < 960
    readonly property real edgeMargin: Config.options.bar.cornerStyle === 1 ? Appearance.sizes.hyprlandGapsOut + 10 : 10

    Loader {
        active: Config.options.bar.showBackground && Config.options.bar.cornerStyle === 1 && Config.options.bar.floatStyleShadow
        anchors.fill: barBackground
        sourceComponent: StyledRectangularShadow {
            anchors.fill: undefined
            target: barBackground
        }
    }

    Rectangle {
        id: barBackground
        anchors {
            fill: parent
            margins: Config.options.bar.cornerStyle === 1 ? Appearance.sizes.hyprlandGapsOut : 0
        }
        color: Config.options.bar.showBackground ? Appearance.colors.colLayer0 : "transparent"
        radius: Config.options.bar.cornerStyle === 1 ? Appearance.rounding.windowRounding : 0
        border.width: Config.options.bar.cornerStyle === 1 ? 1 : 0
        border.color: Appearance.colors.colLayer0Border
    }

    ActiveWindow {
        anchors.left: parent.left
        anchors.leftMargin: root.edgeMargin
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, Math.min(implicitWidth, workspaceGroup.x - root.edgeMargin - 10))
        height: implicitHeight
        visible: width >= 46
    }

    BarGroup {
        id: workspaceGroup
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -Math.min(
            Math.max(0, (root.width - width) / 2 - root.edgeMargin),
            Math.max(0, (root.width + width) / 2 + status.width + 14 - controls.x))
        anchors.verticalCenter: parent.verticalCenter

        Workspaces {
            Layout.fillHeight: true
            workspaceButtonWidth: Math.max(17, Math.min(26, Math.floor(root.width / 22)))
        }
    }

    Rectangle {
        id: status
        anchors.left: workspaceGroup.right
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: statusRow.implicitWidth + 22
        height: Math.max(30, statusRow.implicitHeight + 4)
        radius: Appearance.rounding.small
        color: Appearance.colors.colLayer1
        border.width: 1
        border.color: Appearance.colors.colLayer0Border

        RowLayout {
            id: statusRow
            anchors.centerIn: parent
            spacing: 9

            ClockWidget {
                showDate: (Config.options.bar.verbose || root.width >= 1100) && !root.compact
            }

            Rectangle {
                visible: Battery.available
                Layout.preferredWidth: 1
                Layout.preferredHeight: 16
                color: Appearance.colors.colOutlineVariant
            }

            RowLayout {
                id: batteryStatus
                visible: Battery.available
                spacing: 6

                readonly property bool low: Battery.percentage <= Config.options.battery.low / 100
                readonly property color chargeColor: Battery.isCharging ? Appearance.m3colors.m3success
                    : low ? Appearance.colors.colError : Appearance.colors.colPrimary

                MaterialSymbol {
                    text: Battery.isCharging ? "battery_charging_full" : "battery_full"
                    iconSize: Appearance.font.pixelSize.larger
                    color: batteryStatus.chargeColor
                }

                ColumnLayout {
                    Layout.minimumWidth: root.compact ? 31 : 43
                    spacing: 2

                    StyledText {
                        text: Math.round(Battery.percentage * 100) + "%"
                        font.family: Appearance.font.family.numbers
                        font.variableAxes: ({})
                        font.pixelSize: Appearance.font.pixelSize.smallie
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                    }

                    Rectangle {
                        visible: !root.compact
                        Layout.fillWidth: true
                        Layout.preferredHeight: 3
                        radius: height / 2
                        color: Appearance.colors.colOutlineVariant

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, Battery.percentage))
                            height: parent.height
                            radius: parent.radius
                            color: batteryStatus.chargeColor
                        }
                    }
                }
            }
        }
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: root.edgeMargin
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7

        KeyboardLayoutSwitch {}

        RippleButton {
            id: widgetsButton
            width: widgetLabel.implicitWidth + (widgetText.visible ? 19 : 12)
            height: 30
            buttonRadius: Appearance.rounding.small
            colBackground: Appearance.colors.colLayer1
            colBackgroundHover: Appearance.colors.colLayer1Hover
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            toggled: root.widgetWorkspace
            enabled: root.monitor !== null
            Accessible.name: root.widgetWorkspace ? "Close widgets" : "Open widgets"

            readonly property color foreground: toggled
                ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0

            onClicked: Quickshell.execDetached(["hyprctl", "eval",
                'require("custom.widget_workspace").toggle(' + JSON.stringify(root.monitor.name) + ')'])

            RowLayout {
                id: widgetLabel
                anchors.centerIn: parent
                spacing: 6

                MaterialSymbol {
                    text: "dashboard"
                    fill: widgetsButton.toggled ? 1 : 0
                    iconSize: Appearance.font.pixelSize.large
                    color: widgetsButton.toggled ? widgetsButton.foreground : Appearance.colors.colPrimary
                }

                StyledText {
                    id: widgetText
                    visible: !root.compact
                    text: "Widgets"
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.DemiBold
                    color: widgetsButton.foreground
                }
            }

            StyledToolTip { text: root.widgetWorkspace ? "Close widgets" : "Widgets · Super+Tab" }
        }
    }
}
