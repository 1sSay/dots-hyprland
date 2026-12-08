pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets

Item {
    id: root

    readonly property ShellScreen screen: root.QsWindow.window?.screen ?? null
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
    readonly property bool widgetWorkspace: monitor?.activeWorkspace?.id === 11
    readonly property bool compact: (screen?.width ?? 0) <= Appearance.sizes.barHellaShortenScreenWidthThreshold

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
        anchors {
            left: parent.left
            right: middleSection.left
            top: parent.top
            bottom: parent.bottom
            leftMargin: Appearance.rounding.screenRounding + 8
            rightMargin: 14
        }
    }

    Row {
        id: middleSection
        anchors {
            top: parent.top
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
        }
        spacing: 4

        Item { width: clockGroup.width }

        BarGroup {
            anchors.verticalCenter: parent.verticalCenter
            Workspaces {
                Layout.fillHeight: true
            }
        }

        BarGroup {
            id: clockGroup
            anchors.verticalCenter: parent.verticalCenter

            ClockWidget {
                showDate: Config.options.bar.verbose && !root.compact
                Layout.alignment: Qt.AlignVCenter
            }

            BatteryIndicator {
                visible: Battery.available
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    RippleButton {
        id: centreButton
        anchors {
            right: parent.right
            rightMargin: Appearance.rounding.screenRounding + 3
            verticalCenter: parent.verticalCenter
        }

        implicitWidth: indicators.implicitWidth + 18
        implicitHeight: indicators.implicitHeight + 9
        buttonRadius: Appearance.rounding.full
        colBackground: "transparent"
        colBackgroundHover: Appearance.colors.colLayer1Hover
        colBackgroundToggled: Appearance.colors.colSecondaryContainer
        colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
        toggled: root.widgetWorkspace
        readonly property color foreground: toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer0

        onClicked: {
            if (root.monitor && root.monitor !== Hyprland.focusedMonitor)
                Hyprland.dispatch('hl.dsp.focus({ monitor = ' + JSON.stringify(root.monitor.name) + ' })');
            const workspace = root.widgetWorkspace ? "previous_per_monitor" : "11";
            Hyprland.dispatch('hl.dsp.focus({ workspace = "' + workspace + '" })');
        }

        RowLayout {
            id: indicators
            anchors.centerIn: parent
            spacing: 9

            HyprlandXkbIndicator {
                Layout.alignment: Qt.AlignVCenter
                color: centreButton.foreground
            }

            MaterialSymbol {
                text: !Network.wifiEnabled ? "signal_wifi_off"
                    : Network.wifiStatus !== "connected" ? "wifi_find"
                    : (Network.active?.strength ?? 0) > 83 ? "signal_wifi_4_bar"
                    : (Network.active?.strength ?? 0) > 67 ? "network_wifi"
                    : (Network.active?.strength ?? 0) > 50 ? "network_wifi_3_bar"
                    : (Network.active?.strength ?? 0) > 33 ? "network_wifi_2_bar"
                    : (Network.active?.strength ?? 0) > 17 ? "network_wifi_1_bar" : "signal_wifi_0_bar"
                iconSize: Appearance.font.pixelSize.larger
                color: centreButton.foreground
            }
        }

        StyledToolTip { text: root.widgetWorkspace ? "Закрыть центр виджетов" : "Центр виджетов · Super+Tab" }
    }
}
