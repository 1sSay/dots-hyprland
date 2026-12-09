pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "../../common/functions/WorkspaceSlots.js" as WorkspaceSlots

Rectangle {
    id: root

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(QsWindow.window?.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
    readonly property bool focused: monitor && Hyprland.focusedMonitor === monitor
    readonly property bool widgetsOpen: monitor?.activeWorkspace?.id === WorkspaceSlots.widgetWorkspaceId
    readonly property var biggestWindow: HyprlandData.biggestWindowForWorkspace(monitor?.activeWorkspace?.id)
    readonly property string title: widgetsOpen ? "Widgets"
        : (focused && activeWindow?.activated ? activeWindow.title : biggestWindow?.title)
            || Translation.tr("Desktop")
    readonly property string appId: widgetsOpen ? ""
        : (focused && activeWindow?.activated ? activeWindow.appId : biggestWindow?.class) || ""

    readonly property bool wantsDetails: hover.hovered && (appId !== "" || titleLabel.truncated)
    property bool hoveredLongEnough: false
    onWantsDetailsChanged: {
        if (!wantsDetails)
            hoveredLongEnough = false;
    }

    implicitWidth: Math.min(380, titleLabel.implicitWidth + 26)
    implicitHeight: 30
    radius: Appearance.rounding.small
    color: hover.hovered ? Appearance.colors.colLayer1Hover : Appearance.colors.colLayer1
    border.width: 1
    border.color: Appearance.colors.colLayer0Border

    StyledText {
        id: titleLabel
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 13
        text: root.title
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Appearance.colors.colOnLayer0
        font.pixelSize: Appearance.font.pixelSize.smallie
        font.weight: Font.DemiBold
    }

    HoverHandler { id: hover }

    Timer {
        interval: 300
        running: root.wantsDetails
        onTriggered: root.hoveredLongEnough = true
    }

    PopupWindow {
        visible: root.wantsDetails && root.hoveredLongEnough
        anchor.item: root
        anchor.edges: Edges.Left | (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
        anchor.gravity: Edges.Right | (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
        anchor.margins.top: Config.options.bar.bottom ? 6 : 0
        anchor.margins.bottom: Config.options.bar.bottom ? 0 : 6
        implicitWidth: popupLabel.width + 24
        implicitHeight: popupLabel.implicitHeight + 16
        color: "transparent"
        mask: Region {}

        Rectangle {
            anchors.fill: parent
            color: Appearance.colors.colLayer2Base
            border.width: 1
            border.color: Appearance.colors.colLayer0Border
            radius: Appearance.rounding.small

            StyledText {
                id: popupLabel
                anchors.centerIn: parent
                width: Math.min(implicitWidth, 380)
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: titleLabel.truncated && root.appId ? root.title + "\n" + root.appId
                    : root.appId || root.title
                color: Appearance.colors.colOnLayer2
                font.pixelSize: Appearance.font.pixelSize.smaller
            }
        }
    }
}
