pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.sidebarLeft
import "../../common/functions/WorkspaceSlots.js" as WorkspaceSlots

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: panel

        required property ShellScreen modelData
        screen: modelData
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
        readonly property bool onWidgets: monitor?.activeWorkspace?.id === WorkspaceSlots.widgetWorkspaceId && !GlobalStates.screenLocked
        property bool activated: false
        property real reveal: onWidgets ? 1 : 0
        property var pendingAction: null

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
                Quickshell.execDetached(["hyprctl", "eval",
                    `require("custom.widget_workspace").close(${JSON.stringify(monitor.name)})`]);
        }

        function runOnDesktop(action): void {
            pendingAction = action;
            leave();
            desktopAction.start();
        }

        onOnWidgetsChanged: {
            if (onWidgets) {
                activated = true;
                Notifications.archiveExpired();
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

        Shortcut {
            sequence: "Escape"
            enabled: panel.onWidgets && !dashboardLoader.item?.dialogOpen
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
                readonly property bool dialogOpen: quickSettings.dialogOpen || notifications.dialogOpen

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
                                    text: "Codex is disabled in Quickshell settings"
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

                        QuickSettingsTile {
                            id: quickSettings
                            Layout.fillWidth: true
                            Layout.preferredHeight: 248
                            dialogParent: dashboard
                            dashboardOpen: panel.onWidgets
                            runOnDesktop: action => panel.runOnDesktop(action)
                        }

                        ResourcesTile {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 340
                        spacing: 12

                        NotificationsTile {
                            id: notifications
                            dialogParent: dashboard
                            dashboardOpen: panel.onWidgets
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredHeight: 488
                        }

                        CalendarTile {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 304
                        }
                    }
                }
            }
        }
    }
}
