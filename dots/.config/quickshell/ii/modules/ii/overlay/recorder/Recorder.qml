pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.overlay

StyledOverlayWidget {
    id: root
    minimumWidth: 310
    minimumHeight: 130
    property var runOnDesktop: null

    property bool monitorRecording: false
    property bool recording: false

    Timer {
        interval: 1200
        repeat: true
        triggeredOnStart: true
        running: root.monitorRecording
        onTriggered: recordingProbe.running = true
    }

    Process {
        id: recordingProbe
        command: ["pidof", "wf-recorder"]
        onExited: exitCode => root.recording = exitCode === 0
    }

    function run(action) {
        if (runOnDesktop) {
            runOnDesktop(action);
        } else {
            GlobalStates.overlayOpen = false;
            action();
        }
    }

    contentItem: OverlayBackground {
        id: contentItem
        radius: root.contentRadius
        color: root.embedded ? "transparent" : Appearance.m3colors.m3surfaceContainer
        property real padding: 8
        ColumnLayout {
            id: contentColumn
            anchors.centerIn: parent
            spacing: root.embedded ? 0 : 10

            Row {
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                spacing: 10

                BigRecorderButton {
                    materialSymbol: "screenshot_region"
                    name: root.embedded ? "Снимок области" : "Screenshot region"
                    onClicked: {
                        root.run(() => Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", "screenshot"]));
                    }
                }

                BigRecorderButton {
                    materialSymbol: "photo_camera"
                    name: root.embedded ? "Снимок экрана" : "Screenshot"
                    onClicked: {
                        root.run(() => Quickshell.execDetached(["bash", "-c", "grim - | wl-copy"]));
                    }
                }

                BigRecorderButton {
                    materialSymbol: root.embedded && root.recording ? "stop" : "screen_record"
                    name: root.embedded ? (root.recording ? "Остановить запись" : "Запись области") : "Record region"
                    recordingActive: root.embedded && root.recording
                    onClicked: {
                        root.run(() => Quickshell.execDetached(["qs", "-p", Quickshell.shellPath(""), "ipc", "call", "region", "recordWithSound"]));
                    }
                }
                
                BigRecorderButton {
                    materialSymbol: root.embedded && root.recording ? "stop_circle" : "capture"
                    name: root.embedded ? (root.recording ? "Остановить запись" : "Запись экрана") : "Record screen"
                    recordingActive: root.embedded && root.recording
                    onClicked: {
                        root.run(() => Quickshell.execDetached([Directories.recordScriptPath, "--fullscreen", "--sound"]));
                    }
                }
            }

            RippleButton {
                visible: !root.embedded
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.fillWidth: false
                buttonRadius: height / 2
                colBackground: Appearance.colors.colLayer3
                colBackgroundHover: Appearance.colors.colLayer3Hover
                colRipple: Appearance.colors.colLayer3Active
                onClicked: {
                    root.run(() => Qt.openUrlExternally(`file://${Config.options.screenRecord.savePath}`));
                }
                contentItem: Row {
                    anchors.centerIn: parent
                    spacing: 6
                    MaterialSymbol {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "animated_images"
                        iconSize: 20
                    }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Translation.tr("Open recordings folder")
                    }
                }
            }
        }
    }

    component BigRecorderButton: RippleButton {
        id: bigButton
        required property string materialSymbol
        required property string name
        property bool recordingActive: false
        implicitHeight: root.embedded ? 38 : 66
        Accessible.name: name
        implicitWidth: implicitHeight
        buttonRadius: height / 2

        colBackground: recordingActive ? Appearance.colors.colErrorContainer : root.embedded ? Appearance.colors.colLayer1 : Appearance.colors.colLayer3
        colBackgroundHover: recordingActive ? Appearance.colors.colErrorContainerHover : root.embedded ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer3Hover
        colRipple: root.embedded ? Appearance.colors.colLayer1Active : Appearance.colors.colLayer3Active

        contentItem: MaterialSymbol {
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: bigButton.materialSymbol
            iconSize: root.embedded ? 20 : 28
            color: bigButton.recordingActive ? Appearance.m3colors.m3onErrorContainer : Appearance.colors.colOnLayer1
        }

        StyledToolTip {
            text: bigButton.name
        }
    }
}
