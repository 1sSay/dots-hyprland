import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions

Rectangle {
    id: root

    property bool show: false
    default property alias contentData: contentColumn.data
    property real backgroundHeight: contentColumn.implicitHeight + dialogBackground.radius * 2
    property real backgroundWidth: 350
    property real backgroundAnimationMovementDistance: 18
    property real reveal: show ? 1 : 0

    signal dismiss()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (root.show) root.dismiss();
            event.accepted = true;
        }
    }

    color: ColorUtils.transparentize(Appearance.colors.colScrim, 1 - reveal)
    visible: show || reveal > 0
    radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

    Behavior on reveal {
        NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: root.show ? Easing.OutCubic : Easing.InCubic
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: if (root.show) root.dismiss()
    }

    Rectangle {
        id: dialogBackground
        anchors.centerIn: parent
        width: root.backgroundWidth
        height: root.backgroundHeight
        radius: Appearance.rounding.large
        color: Appearance.m3colors.m3surfaceContainerHigh
        opacity: root.reveal
        scale: 0.96 + 0.04 * root.reveal
        transform: Translate { y: (1 - root.reveal) * root.backgroundAnimationMovementDistance }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
        }

        ColumnLayout {
            id: contentColumn
            anchors {
                fill: parent
                margins: dialogBackground.radius
            }
            spacing: 16
            enabled: root.show
        }
    }
}
