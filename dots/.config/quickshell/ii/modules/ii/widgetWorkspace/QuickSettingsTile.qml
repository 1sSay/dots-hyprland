pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.models.quickToggles
import qs.modules.common.widgets
import qs.modules.ii.overlay
import qs.modules.ii.overlay.recorder
import qs.modules.ii.sidebarRight

DashboardTile {
    id: tile
    title: "Быстрые настройки"
    symbol: "instant_mix"

    required property Item dialogParent
    required property bool dashboardOpen
    required property var runOnDesktop

    property bool captureOpen: false
    readonly property bool dialogOpen: dialogHost.dialogOpen || captureOpen

    onDashboardOpenChanged: {
        if (dashboardOpen) return;
        captureOpen = false;
        dialogHost.closeDialogs();
    }

    NetworkToggle { id: network }
    BluetoothToggle { id: bluetooth }
    NightLightToggle { id: nightLight }
    DarkModeToggle { id: appearance }
    IdleInhibitorToggle { id: idle }

    QuickToggleModel {
        id: capture
        name: "Захват экрана"
        icon: "screenshot_monitor"
        mainAction: () => tile.captureOpen = true
    }

    Loader {
        parent: tile.dialogParent
        anchors.fill: parent
        z: 10
        active: tile.captureOpen
        onLoaded: item.forceActiveFocus()

        sourceComponent: WindowDialog {
            show: true
            backgroundWidth: Math.min(width - 16, 344)
            backgroundHeight: 154
            backgroundAnimationMovementDistance: 14
            onDismiss: tile.captureOpen = false

            RowLayout {
                Layout.fillWidth: true

                WindowDialogTitle {
                    Layout.fillWidth: true
                    text: capture.name
                }
                DashboardAction {
                    symbol: "close"
                    label: "Закрыть"
                    onClicked: tile.captureOpen = false
                }
            }

            Recorder {
                Layout.fillWidth: true
                Layout.preferredHeight: 50
                embedded: true
                monitorRecording: tile.captureOpen
                modelData: OverlayContext.availableWidgets.find(widget => widget.identifier === "recorder")
                runOnDesktop: action => tile.runOnDesktop(action)
            }
        }
    }

    SidebarRightContent {
        id: dialogHost
        dialogsOnly: true
        dialogParent: tile.dialogParent
        runOnDesktop: tile.runOnDesktop
    }

    RowLayout {
        anchors.fill: parent
        spacing: 9

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 420
            columns: 2
            uniformCellWidths: true
            uniformCellHeights: true
            rowSpacing: 6
            columnSpacing: 6

            Setting {
                model: network
                label: "Wi-Fi"
                detail: network.toggled ? network.statusText : "Выключен"
                menu: () => dialogHost.showWifiDialog = true
            }
            Setting {
                model: bluetooth
                label: "Bluetooth"
                detail: !bluetooth.available ? "Нет адаптера" : !bluetooth.toggled ? "Выключен"
                        : BluetoothStatus.firstActiveDevice?.name || "Нет подключений"
                menu: () => dialogHost.showBluetoothDialog = true
            }
            Setting {
                model: nightLight
                label: "Ночной свет"
                detail: nightLight.toggled ? "Включён" : "Выключен"
                menu: () => dialogHost.showNightLightDialog = true
            }
            Setting {
                model: appearance
                label: "Тёмная тема"
            }
            Setting {
                model: idle
                label: "Без сна"
            }
            Setting {
                model: capture
                label: capture.name
                detail: "Снимки и запись"
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 330
            color: Appearance.colors.colLayer1
            radius: 13

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 9
                spacing: 4

                StyledText {
                    text: "Яркость и звук"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Appearance.colors.colSubtext
                }

                QuickSliders {
                    Layout.fillWidth: true
                    compact: true
                    color: "transparent"
                    horizontalPadding: 0
                    verticalPadding: 0
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    RippleButton {
                        id: mixer
                        Layout.fillWidth: true
                        implicitHeight: 34
                        buttonRadius: height / 2
                        colBackground: Appearance.colors.colSecondaryContainer
                        colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                        text: "Микшер"
                        onClicked: dialogHost.showAudioOutputDialog = true

                        contentItem: RowLayout {
                            spacing: 6
                            Item { Layout.fillWidth: true }
                            MaterialSymbol {
                                text: "tune"
                                iconSize: 17
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                            StyledText {
                                text: mixer.text
                                font.weight: Font.DemiBold
                                color: Appearance.m3colors.m3onSecondaryContainer
                            }
                            Item { Layout.fillWidth: true }
                        }
                    }
                    DashboardAction {
                        symbol: "settings"
                        label: "Настройки Quickshell"
                        onClicked: tile.runOnDesktop(() => Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]))
                    }
                    DashboardAction {
                        symbol: "power_settings_new"
                        label: "Меню сеанса"
                        onClicked: tile.runOnDesktop(() => GlobalStates.sessionOpen = true)
                    }
                }
            }
        }
    }

    component Setting: Rectangle {
        id: setting
        required property QuickToggleModel model
        required property string label
        property string detail: model.toggled ? "Включено" : "Выключено"
        property var menu: null

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 48
        radius: 13
        color: model.toggled ? Appearance.colors.colSecondaryContainer : Appearance.colors.colLayer1
        Behavior on color { ColorAnimation { duration: 180 } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 2

            RippleButton {
                Layout.fillWidth: true
                Layout.fillHeight: true
                enabled: setting.model.available
                buttonRadius: 9
                colBackgroundHover: setting.model.toggled ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
                Accessible.name: setting.label + ", " + setting.detail
                altAction: setting.menu
                onClicked: setting.model.mainAction()

                contentItem: RowLayout {
                    spacing: 8

                    MaterialSymbol {
                        text: setting.model.icon
                        iconSize: 19
                        color: setting.model.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colPrimary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: setting.label
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            color: setting.model.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
                            elide: Text.ElideRight
                        }
                        StyledText {
                            Layout.fillWidth: true
                            text: setting.detail
                            color: setting.model.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colSubtext
                            opacity: setting.model.toggled ? 0.8 : 1
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            DashboardAction {
                visible: setting.menu !== null
                enabled: setting.model.available
                implicitWidth: 28
                implicitHeight: 28
                iconSize: 16
                symbol: "chevron_right"
                label: "Настроить " + setting.label
                colBackground: "transparent"
                colBackgroundHover: setting.model.toggled ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colLayer1Hover
                onClicked: setting.menu()
            }
        }
    }
}
