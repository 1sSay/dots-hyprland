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
    property bool showBothDevices: false
    property var runOnDesktop: null

    backgroundWidth: Math.min(width - 16, showBothDevices ? 740 : 350)
    readonly property bool wide: backgroundWidth >= 550
    backgroundHeight: Math.min(height - 16, showBothDevices ? (wide ? 470 : 650) : 520)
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
            text: root.showBothDevices ? "Audio mixer" : root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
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

    GridLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        columns: root.wide ? 2 : 1
        uniformCellWidths: true
        uniformCellHeights: true
        columnSpacing: 12
        rowSpacing: 10

        VolumeDialogContent {
            visible: root.isSink || root.showBothDevices
            Layout.fillWidth: true
            Layout.fillHeight: true
            isSink: true
        }

        VolumeDialogContent {
            visible: !root.isSink || root.showBothDevices
            Layout.fillWidth: true
            Layout.fillHeight: true
            isSink: false
        }
    }

    DialogButton {
        Layout.alignment: Qt.AlignRight
        buttonText: root.showBothDevices ? "Advanced audio settings" : Translation.tr("Details")
        onClicked: {
            const openMixer = () => Quickshell.execDetached(["bash", "-c", Config.options.apps.volumeMixer]);
            if (root.runOnDesktop) root.runOnDesktop(openMixer);
            else openMixer();
            root.dismiss();
            GlobalStates.sidebarRightOpen = false;
        }
    }

}
