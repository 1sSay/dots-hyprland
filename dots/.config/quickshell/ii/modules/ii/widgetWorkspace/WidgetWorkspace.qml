pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.bar as BarWidgets
import qs.modules.ii.mediaControls
import qs.modules.ii.sidebarLeft
import qs.modules.ii.sidebarRight
import qs.modules.ii.sidebarRight.calendar
import qs.modules.ii.sidebarRight.notifications
import qs.modules.ii.sidebarRight.pomodoro
import qs.modules.ii.sidebarRight.todo

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: panel

        required property ShellScreen modelData
        screen: modelData
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
        readonly property bool onWidgets: monitor?.activeWorkspace?.id === 11 && !GlobalStates.screenLocked
        property bool activated: false
        property real reveal: onWidgets ? 1 : 0
        property var pendingAction: null
        property list<real> visualizerPoints: []

        visible: !GlobalStates.screenLocked && (onWidgets || reveal > 0)
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "desktopconfig:widgets"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: onWidgets ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        function leave(): void {
            if (onWidgets)
                Hyprland.dispatch('hl.dsp.focus({ workspace = "previous_per_monitor" })');
        }

        function runOnDesktop(action): void {
            pendingAction = action;
            leave();
            desktopAction.start();
        }

        onOnWidgetsChanged: {
            if (onWidgets) {
                activated = true;
                Notifications.timeoutAll();
                Notifications.markAllRead();
            }
        }
        Component.onCompleted: {
            if (onWidgets) activated = true;
        }

        Behavior on reveal {
            NumberAnimation {
                duration: panel.onWidgets ? 240 : 170
                easing.type: panel.onWidgets ? Easing.OutCubic : Easing.InCubic
            }
        }

        Timer {
            id: desktopAction
            interval: 200
            onTriggered: {
                const action = panel.pendingAction;
                panel.pendingAction = null;
                if (!panel.onWidgets && !GlobalStates.screenLocked && action)
                    action();
            }
        }

        Process {
            running: panel.onWidgets && (MprisController.activePlayer?.isPlaying ?? false)
            command: ["cava", "-p", FileUtils.trimFileProtocol(Directories.scriptPath) + "/cava/raw_output_config.txt"]
            onRunningChanged: if (!running) panel.visualizerPoints = []
            stdout: SplitParser {
                onRead: data => {
                    panel.visualizerPoints = data.split(";").map(value => parseFloat(value)).filter(Number.isFinite);
                }
            }
        }

        Shortcut {
            sequence: "Escape"
            enabled: panel.onWidgets
            onActivated: panel.leave()
        }

        Rectangle {
            anchors.fill: parent
            opacity: panel.reveal
            gradient: Gradient {
                GradientStop { position: 0.0; color: Appearance.colors.colLayer1 }
                GradientStop { position: 1.0; color: Appearance.colors.colLayer0 }
            }
        }

        Loader {
            id: dashboardLoader
            anchors.centerIn: parent
            width: Math.min(1420, Math.max(0, panel.width - 44))
            height: Math.min(804, Math.max(0, panel.height - 44))
            active: panel.activated
            opacity: panel.reveal
            enabled: panel.onWidgets
            transform: Translate { y: (1 - panel.reveal) * 9 }

            sourceComponent: Item {
                id: dashboard

                RowLayout {
                    anchors.fill: parent
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 420
                        spacing: 12

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 238
                            Layout.minimumHeight: 218
                            title: "Быстрые настройки"
                            symbol: "instant_mix"

                            Flickable {
                                id: quickScroll
                                anchors.fill: parent
                                contentWidth: width
                                contentHeight: Math.max(height, quickSettings.controlsHeight)
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true

                                SidebarRightContent {
                                    id: quickSettings
                                    width: quickScroll.width
                                    height: quickScroll.contentHeight
                                    controlsOnly: true
                                    sidebarPadding: 1
                                    dialogParent: dashboard
                                    runOnDesktop: action => panel.runOnDesktop(action)
                                    Connections {
                                        target: panel
                                        function onOnWidgetsChanged() {
                                            if (!panel.onWidgets) {
                                                quickSettings.closeDialogs();
                                                quickSettings.editMode = false;
                                                quickScroll.contentY = 0;
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 154
                            title: "Яркость и громкость"
                            symbol: "tune"

                            Flickable {
                                id: sliderScroll
                                anchors.fill: parent
                                contentWidth: width
                                contentHeight: Math.max(height, sliders.implicitHeight)
                                boundsBehavior: Flickable.StopAtBounds
                                clip: true

                                QuickSliders {
                                    id: sliders
                                    width: sliderScroll.width
                                    height: sliderScroll.contentHeight
                                    horizontalPadding: 9
                                }
                            }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 139
                            title: "Ресурсы"
                            symbol: "memory"

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 5

                                BarWidgets.Resources {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredWidth: implicitWidth
                                    Layout.preferredHeight: implicitHeight
                                    alwaysShowAllResources: true
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "CPU " + Math.round(ResourceUsage.cpuUsage * 100) + "%  ·  ОЗУ "
                                          + Math.round(ResourceUsage.memoryUsedPercentage * 100) + "%"
                                    color: Appearance.colors.colSubtext
                                    font.pixelSize: Appearance.font.pixelSize.small
                                }

                                StyledText {
                                    Layout.alignment: Qt.AlignHCenter
                                    visible: ResourceUsage.fan1Rpm !== null || ResourceUsage.fan2Rpm !== null
                                    text: "Вентиляторы  " + (ResourceUsage.fan1Rpm ?? "—") + " / "
                                          + (ResourceUsage.fan2Rpm ?? "—") + " об/мин"
                                    color: Appearance.colors.colSubtext
                                    font.pixelSize: Appearance.font.pixelSize.small
                                }
                            }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 140
                            title: "Медиа"
                            symbol: "play_circle"

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 4

                                StyledComboBox {
                                    Layout.fillWidth: true
                                    visible: MprisController.players.length > 1
                                    model: MprisController.players
                                    textRole: "identity"
                                    currentIndex: MprisController.players.indexOf(MprisController.activePlayer)
                                    onActivated: index => MprisController.setActivePlayer(MprisController.players[index])
                                }

                                Loader {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    sourceComponent: MprisController.activePlayer ? activeMedia : emptyMedia
                                }
                            }

                            Component {
                                id: activeMedia
                                PlayerControl {
                                    player: MprisController.activePlayer
                                    visualizerPoints: panel.visualizerPoints
                                    radius: Appearance.rounding.normal
                                }
                            }

                            Component {
                                id: emptyMedia
                                Item {
                                    StyledText {
                                        anchors.centerIn: parent
                                        text: "Нет активного проигрывателя"
                                        color: Appearance.colors.colSubtext
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 390
                        spacing: 12

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 301
                            title: "Календарь"
                            symbol: "calendar_month"

                            CalendarWidget {
                                anchors.fill: parent
                                daySize: Math.min(28, Math.floor(Math.max(0, height - 76) / 7))
                            }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 224
                            title: "Уведомления"
                            symbol: "notifications"

                            NotificationList { anchors.fill: parent }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 150
                            id: plannerTile
                            title: "Задачи и таймер"
                            symbol: "schedule"
                            property int tab: 0

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    WorkspaceIconButton {
                                        symbol: "checklist"
                                        label: "Задачи"
                                        toggled: plannerTile.tab === 0
                                        onClicked: plannerTile.tab = 0
                                    }
                                    WorkspaceIconButton {
                                        symbol: "timer"
                                        label: "Таймер"
                                        toggled: plannerTile.tab === 1
                                        onClicked: plannerTile.tab = 1
                                    }
                                }

                                StackLayout {
                                    currentIndex: plannerTile.tab
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    TodoWidget {}
                                    PomodoroWidget {}
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 540
                        spacing: 12

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 310
                            title: "Codex"
                            symbol: "terminal"

                            Loader {
                                anchors.fill: parent
                                sourceComponent: Config.options.policies.ai === 1 ? chat : chatDisabled
                            }
                            Component { id: chat; CodexChat { compact: true } }
                            Component {
                                id: chatDisabled
                                Item {
                                    StyledText {
                                        anchors.centerIn: parent
                                        text: "Codex отключён политикой QS"
                                        color: Appearance.colors.colSubtext
                                    }
                                }
                            }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 260
                            Layout.minimumHeight: 190
                            title: "Инструменты"
                            symbol: "widgets"

                            OverlayTools {
                                anchors.fill: parent
                                runOnDesktop: action => panel.runOnDesktop(action)
                            }
                        }
                    }
                }
            }
        }
    }
}
