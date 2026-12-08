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
import qs.modules.ii.overlay
import qs.modules.ii.overlay.recorder
import qs.modules.ii.mediaControls
import qs.modules.ii.sidebarLeft
import qs.modules.ii.sidebarRight
import qs.modules.ii.sidebarRight.calendar
import qs.modules.ii.sidebarRight.notifications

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

        Loader {
            id: dashboardLoader
            anchors.centerIn: parent
            width: Math.min(1710, Math.max(0, panel.width - 44))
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

                    DashboardTile {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 570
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

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 775
                        spacing: 12

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 242
                            title: "Быстрые настройки"
                            symbol: "instant_mix"

                            RowLayout {
                                anchors.fill: parent
                                spacing: 10

                                Flickable {
                                    id: quickScroll
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.preferredWidth: 420
                                    contentWidth: width
                                    contentHeight: quickSettings.controlsHeight
                                    boundsBehavior: Flickable.StopAtBounds
                                    clip: true

                                    SidebarRightContent {
                                        id: quickSettings
                                        width: quickScroll.width
                                        height: controlsHeight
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

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.preferredWidth: 320
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 8

                                    QuickSliders {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: implicitHeight
                                        horizontalPadding: 8
                                    }

                                    IconAndTextToolbarButton {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: false
                                        iconText: "volume_up"
                                        text: "Микшер"
                                        onClicked: quickSettings.showAudioOutputDialog = true
                                    }
                                }
                            }
                        }

                        ResourcesTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: 318
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: 230
                            spacing: 12

                            DashboardTile {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 398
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

                            DashboardTile {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredWidth: 364
                                title: "Снимки и запись"
                                symbol: "screen_record"

                                Recorder {
                                    anchors.fill: parent
                                    embedded: true
                                    modelData: OverlayContext.availableWidgets.find(widget => widget.identifier === "recorder")
                                    runOnDesktop: action => panel.runOnDesktop(action)
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 340
                        spacing: 12

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: 509
                            title: "Уведомления"
                            symbol: "notifications"

                            NotificationList { anchors.fill: parent }
                        }

                        DashboardTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: 283
                            title: "Календарь"
                            symbol: "calendar_month"

                            CalendarWidget {
                                anchors.fill: parent
                                daySize: Math.min(28, Math.floor((width - 30) / 7),
                                                  Math.floor(Math.max(0, height - 76) / 7))
                            }
                        }
                    }
                }
            }
        }
    }
}
