pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.services

ColumnLayout {
    id: root
    required property bool isSink
    readonly property var defaultNode: isSink ? Audio.sink : Audio.source
    readonly property list<var> appPwNodes: isSink ? Audio.outputAppNodes : Audio.inputAppNodes
    readonly property list<var> devices: isSink ? Audio.outputDevices : Audio.inputDevices
    spacing: 8

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: deviceControls.implicitHeight + 20
        color: Appearance.colors.colLayer1
        radius: 13

        ColumnLayout {
            id: deviceControls
            anchors.fill: parent
            anchors.margins: 10
            spacing: 4

            StyledText {
                text: root.isSink ? "Устройство вывода" : "Устройство ввода"
                font.weight: Font.DemiBold
                font.pixelSize: 12
                color: Appearance.colors.colSubtext
            }
            StyledComboBox {
                Layout.fillWidth: true
                buttonIcon: root.isSink ? "speaker" : "mic"
                enabled: root.devices.length > 0
                textRole: "name"
                model: root.devices.map(node => ({name: Audio.friendlyDeviceName(node)}))
                currentIndex: root.devices.findIndex(item => item === root.defaultNode)
                onActivated: index => {
                    const device = root.devices[index];
                    if (!device) return;
                    if (root.isSink) Audio.setDefaultSink(device);
                    else Audio.setDefaultSource(device);
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: !!root.defaultNode?.audio
                spacing: 8

                RippleButton {
                    implicitWidth: 32
                    implicitHeight: 32
                    buttonRadius: height / 2
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: root.defaultNode?.audio?.muted ? "Включить звук" : "Отключить звук"
                    onClicked: {
                        const audio = root.defaultNode?.audio;
                        if (audio) audio.muted = !audio.muted;
                    }

                    contentItem: MaterialSymbol {
                        text: root.isSink
                              ? (root.defaultNode?.audio?.muted ? "volume_off" : "volume_up")
                              : (root.defaultNode?.audio?.muted ? "mic_off" : "mic")
                        iconSize: 18
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
                StyledSlider {
                    Layout.fillWidth: true
                    configuration: StyledSlider.Configuration.XS
                    value: root.defaultNode?.audio?.volume ?? 0
                    onMoved: {
                        if (root.defaultNode?.audio) root.defaultNode.audio.volume = value;
                    }
                }
                StyledText {
                    Layout.minimumWidth: 39
                    horizontalAlignment: Text.AlignRight
                    text: Math.round((root.defaultNode?.audio?.volume ?? 0) * 100) + "%"
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }

    StyledText {
        Layout.topMargin: 3
        text: root.isSink ? "Звук приложений" : "Микрофон в приложениях"
        font.weight: Font.DemiBold
        font.pixelSize: 12
        color: Appearance.colors.colSubtext
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 54
        color: Appearance.colors.colLayer1
        radius: 13

        StyledListView {
            anchors.fill: parent
            anchors.margins: 8
            clip: true
            spacing: 4
            animateAppearance: false
            model: ScriptModel { values: root.appPwNodes }
            delegate: VolumeMixerEntry {
                required property var modelData
                width: ListView.view.width
                node: modelData
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: root.appPwNodes.length === 0
            text: "Нет активных приложений"
            color: Appearance.colors.colSubtext
        }
    }
}
