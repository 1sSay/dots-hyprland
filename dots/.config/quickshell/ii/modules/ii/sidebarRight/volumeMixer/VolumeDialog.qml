pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

WindowDialog {
    id: root
    property bool isSink: true
    property bool showDeviceTabs: false
    property bool outputSelected: isSink
    property var runOnDesktop: null

    backgroundWidth: Math.min(width - 16, showDeviceTabs ? 550 : 350)
    backgroundHeight: Math.min(height - 16, showDeviceTabs ? 470 : 520)
    backgroundAnimationMovementDistance: 14

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        MaterialSymbol {
            text: "instant_mix"
            iconSize: 24
            color: Appearance.colors.colPrimary
        }
        StyledText {
            Layout.fillWidth: true
            text: root.showDeviceTabs ? "Микшер" : root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
            font.pixelSize: 22
            font.weight: Font.DemiBold
        }
        RippleButton {
            implicitWidth: 34
            implicitHeight: 34
            buttonRadius: height / 2
            colBackground: Appearance.colors.colLayer2
            Accessible.name: Translation.tr("Done")
            onClicked: root.dismiss()

            contentItem: MaterialSymbol {
                text: "close"
                iconSize: 20
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    RowLayout {
        visible: root.showDeviceTabs
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: 2
            RippleButton {
                id: tab
                required property int index
                readonly property string label: index === 0 ? "Вывод" : "Ввод"
                readonly property string symbol: index === 0 ? "speaker" : "mic"
                toggled: root.outputSelected === (index === 0)
                onClicked: root.outputSelected = index === 0
                Layout.fillWidth: true
                implicitHeight: 38
                buttonRadius: 11
                colBackground: Appearance.colors.colLayer1
                colBackgroundToggled: Appearance.colors.colSecondaryContainer
                colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
                Accessible.name: label

                contentItem: RowLayout {
                    spacing: 7

                    Item { Layout.fillWidth: true }
                    MaterialSymbol {
                        text: tab.symbol
                        iconSize: 18
                        color: tab.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
                    }
                    StyledText {
                        text: tab.label
                        font.weight: Font.DemiBold
                        color: tab.toggled ? Appearance.m3colors.m3onSecondaryContainer : Appearance.colors.colOnLayer1
                    }
                    Item { Layout.fillWidth: true }
                }
            }
        }
    }

    VolumeDialogContent {
        Layout.fillWidth: true
        Layout.fillHeight: true
        isSink: root.outputSelected
    }

    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: root.showDeviceTabs ? "Дополнительные настройки" : Translation.tr("Details")
        onClicked: {
            const openMixer = () => Quickshell.execDetached(["bash", "-c", Config.options.apps.volumeMixer]);
            if (root.runOnDesktop) root.runOnDesktop(openMixer);
            else openMixer();
            root.dismiss();
            GlobalStates.sidebarRightOpen = false;
        }
    }

}
