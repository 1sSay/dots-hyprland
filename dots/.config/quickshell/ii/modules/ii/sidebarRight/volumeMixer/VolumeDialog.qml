pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire

WindowDialog {
    id: root
    property bool isSink: true
    property bool showDeviceTabs: false
    backgroundHeight: 600

    WindowDialogTitle {
        text: root.showDeviceTabs ? "Микшер" : root.isSink ? Translation.tr("Audio output") : Translation.tr("Audio input")
    }

    WindowDialogSeparator {
        Layout.topMargin: -22
        Layout.leftMargin: 0
        Layout.rightMargin: 0
    }

    Loader {
        id: deviceTabs
        active: root.showDeviceTabs
        visible: active
        Layout.fillWidth: true
        sourceComponent: SecondaryTabBar {
            currentIndex: root.isSink ? 0 : 1
            SecondaryTabButton { buttonIcon: "media_output"; buttonText: Translation.tr("Output") }
            SecondaryTabButton { buttonIcon: "mic"; buttonText: Translation.tr("Input") }
        }
    }

    VolumeDialogContent {
        isSink: deviceTabs.item ? deviceTabs.item.currentIndex === 0 : root.isSink
    }

    WindowDialogButtonRow {
        DialogButton {
            buttonText: Translation.tr("Details")
            onClicked: {
                Quickshell.execDetached(["bash", "-c", `${Config.options.apps.volumeMixer}`]);
                GlobalStates.sidebarRightOpen = false;
            }
        }

        Item {
            Layout.fillWidth: true
        }

        DialogButton {
            buttonText: Translation.tr("Done")
            onClicked: root.dismiss()
        }
    }
}
