//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Pipewire

Variants {
    model: Quickshell.screens

    PanelWindow {
        id: root

        required property ShellScreen modelData
        screen: modelData
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)
        visible: monitor?.activeWorkspace?.id === 11
        color: "#161820"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "desktopconfig:widgets"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        readonly property color surface: "#20232e"
        readonly property color surfaceHover: "#2b3040"
        readonly property color line: "#353b4c"
        readonly property color foreground: "#edf0f9"
        readonly property color secondary: "#aeb7cd"
        readonly property color accent: "#b8bfff"
        readonly property string returnCommand: 'hl.dsp.focus({ workspace = "previous_per_monitor" })'
        readonly property var actions: [
            { name: "Главная", icon: "\ue88a", description: "" },
            { name: "Оформление", icon: "\ue40a", description: "Тема, обои и панели end-4" },
            { name: "Звук", icon: "\ue050", description: "Громкость, динамики и микрофон" },
            { name: "Сеть", icon: "\ue63e", description: "Wi-Fi, проводная сеть и Bluetooth" },
            { name: "Экраны", icon: "\ue30a", description: "Подключённые мониторы" },
            { name: "Система", icon: "\ue8b8", description: "Процессы и использование ресурсов" }
        ]
        property int page: 0

        function dismiss(): void {
            Quickshell.execDetached(["hyprctl", "dispatch", returnCommand]);
        }

        function openTool(command: list<string>): void {
            Quickshell.execDetached([
                "/bin/sh", "-c", 'hyprctl dispatch "$1" >/dev/null && shift && exec "$@"',
                "widgets", returnCommand, ...command
            ]);
        }

        Shortcut {
            sequence: "Escape"
            onActivated: root.dismiss()
        }

        PwObjectTracker {
            objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
        }

        component Caption: Label {
            color: root.secondary
            font.pixelSize: 15
            wrapMode: Text.WordWrap
        }

        component ActionButton: Button {
            id: action
            property string iconText: ""
            property string subtitle: ""
            property bool selected: false
            implicitHeight: subtitle ? 92 : 46
            implicitWidth: Math.max(130, contentItem.implicitWidth + leftPadding + rightPadding)
            leftPadding: 16
            rightPadding: 16
            hoverEnabled: true

            background: Rectangle {
                radius: 11
                color: action.selected ? "#333a58" : action.hovered || action.activeFocus ? root.surfaceHover : root.surface
                border.color: action.activeFocus ? root.accent : root.line
            }

            contentItem: RowLayout {
                spacing: 12

                Label {
                    visible: action.iconText.length > 0
                    text: action.iconText
                    font.family: "Material Symbols Outlined"
                    font.pixelSize: 23
                    color: root.accent
                }

                ColumnLayout {
                    spacing: 4
                    Layout.fillWidth: true

                    Label {
                        text: action.text
                        color: root.foreground
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Caption {
                        visible: action.subtitle.length > 0
                        text: action.subtitle
                        Layout.fillWidth: true
                    }
                }
            }
        }

        component AudioCard: Frame {
            id: card
            required property PwNode node
            required property string heading
            readonly property var audio: card.node?.ready ? card.node.audio : null
            padding: 18

            background: Rectangle {
                radius: 12
                color: root.surface
                border.color: root.line
            }

            RowLayout {
                anchors.fill: parent
                spacing: 16
                ColumnLayout {
                    Layout.fillWidth: true
                    Label {
                        text: card.heading
                        color: root.foreground
                        font.pixelSize: 17
                    }
                    Caption {
                        text: card.node?.description || "Устройство недоступно"
                        Layout.fillWidth: true
                    }
                }
                Slider {
                    Layout.preferredWidth: 150
                    from: 0
                    to: 1
                    enabled: card.audio !== null
                    value: card.audio?.volume ?? 0
                    onMoved: {
                        if (card.audio)
                            card.audio.volume = value;
                    }
                }
                Label {
                    Layout.preferredWidth: 48
                    text: card.audio ? Math.round(card.audio.volume * 100) + "%" : "—"
                    color: root.foreground
                }
                ActionButton {
                    enabled: card.audio !== null
                    text: card.audio?.muted ? "Включить" : "Отключить"
                    onClicked: {
                        if (card.audio)
                            card.audio.muted = !card.audio.muted;
                    }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Pane {
                Layout.preferredWidth: 230
                Layout.fillHeight: true
                padding: 18
                background: Rectangle { color: "#1b1e28" }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8
                    Label {
                        text: "Настройки"
                        color: root.foreground
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        Layout.bottomMargin: 16
                    }
                    Repeater {
                        model: root.actions
                        ActionButton {
                            required property int index
                            required property var modelData
                            Layout.fillWidth: true
                            text: modelData.name
                            iconText: modelData.icon
                            selected: root.page === index
                            onClicked: root.page = index
                        }
                    }
                    Item { Layout.fillHeight: true }
                    ActionButton {
                        Layout.fillWidth: true
                        text: "Назад · Esc"
                        iconText: "\ue5c4"
                        onClicked: root.dismiss()
                    }
                }
            }

            ScrollView {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: availableWidth
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

                ColumnLayout {
                    width: Math.min(scroll.availableWidth - 64, 1120)
                    x: Math.max(32, (scroll.availableWidth - width) / 2)
                    spacing: 14

                    Label {
                        Layout.topMargin: 36
                        Layout.bottomMargin: root.page === 0 ? 15 : 0
                        text: root.page === 0 ? "Центр управления" : root.actions[root.page].name
                        color: root.foreground
                        font.pixelSize: 38
                        font.weight: Font.DemiBold
                    }
                    Caption {
                        visible: root.page !== 0
                        Layout.fillWidth: true
                        Layout.bottomMargin: 15
                        text: root.actions[root.page].description
                    }

                    GridLayout {
                        visible: root.page === 0
                        Layout.fillWidth: true
                        columns: width >= 580 ? 2 : 1
                        columnSpacing: 12
                        rowSpacing: 12
                        Repeater {
                            model: root.actions.slice(1)
                            ActionButton {
                                required property int index
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.name
                                subtitle: modelData.description
                                iconText: modelData.icon
                                onClicked: root.page = index + 1
                            }
                        }
                    }

                    ActionButton {
                        visible: root.page === 1
                        text: "Открыть настройки end-4"
                        onClicked: {
                            const configHome = Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config";
                            root.openTool(["qs", "-n", "-p", configHome + "/quickshell/ii/settings.qml"]);
                        }
                    }

                    AudioCard {
                        visible: root.page === 2
                        Layout.fillWidth: true
                        node: Pipewire.defaultAudioSink
                        heading: "Вывод звука"
                    }
                    AudioCard {
                        visible: root.page === 2
                        Layout.fillWidth: true
                        node: Pipewire.defaultAudioSource
                        heading: "Микрофон"
                    }

                    ActionButton {
                        visible: root.page === 3
                        text: "Подключения NetworkManager"
                        onClicked: root.openTool(["kitty", "nmtui"])
                    }
                    ActionButton {
                        visible: root.page === 3
                        text: "Открыть быстрые настройки end-4"
                        onClicked: root.openTool(["qs", "-c", "ii", "ipc", "call", "sidebarRight", "open"])
                    }

                    Repeater {
                        model: Quickshell.screens
                        Caption {
                            required property var modelData
                            visible: root.page === 4
                            text: modelData.name + "  ·  " + modelData.width + " × " + modelData.height
                        }
                    }

                    ActionButton {
                        visible: root.page === 5
                        text: "Открыть монитор процессов"
                        onClicked: root.openTool(["kitty", "htop"])
                    }

                    Item { Layout.preferredHeight: 20 }
                }
            }
        }
    }
}
