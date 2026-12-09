import QtQuick
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.services
import qs.modules.common as C
import "../functions/WorkspaceSlots.js" as WorkspaceSlots

NestableObject {
    id: root

    required property HyprlandMonitor monitor
    readonly property var liveMonitorData: HyprlandData.monitors.find(m => m.id === monitor.id)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
    readonly property int activeWorkspace: monitor?.activeWorkspace?.id ?? 1
    readonly property bool currentWorkspaceNotFake: activeWindow?.activated ?? false // Active empty workspace = fake. At least, that's how I like to call it.
    readonly property int fakeWorkspace: currentWorkspaceNotFake ? -9999 : activeWorkspace
    readonly property int groupSize: Math.min(WorkspaceSlots.lastDesktopId, Math.max(1, C.Config.options.bar.workspaces.shown))
    readonly property int group: WorkspaceSlots.isDesktop(activeWorkspace) ? Math.floor((activeWorkspace - 1) / groupSize) : 0
    readonly property int groupStart: group * groupSize + WorkspaceSlots.firstDesktopId
    readonly property int shownCount: Math.min(groupSize, WorkspaceSlots.lastDesktopId - groupStart + 1)
    readonly property int activeIndex: WorkspaceSlots.isDesktop(activeWorkspace) ? activeWorkspace - groupStart : -1
    readonly property var specialWorkspace: liveMonitorData?.specialWorkspace
    readonly property string specialWorkspaceName: specialWorkspace?.name.replace("special:", "") ?? "special"
    readonly property bool specialWorkspaceActive: specialWorkspaceName !== ""

    property list<bool> occupied: []
    property list<var> biggestWindow: occupied.map((_, index) => {
        const wsId = getWorkspaceIdAt(index);
        var biggestWindow = HyprlandData.biggestWindowForWorkspace(wsId);
        return biggestWindow;
    })

    function getWorkspaceIdAt(index) {
        return index >= 0 && index < root.shownCount ? root.groupStart + index : -1;
    }

    // Function to update workspaceOccupied
    function updateWorkspaceOccupied() {
        root.occupied = Array.from({
            length: root.shownCount
        }, (_, i) => {
            const thisWorkspaceId = getWorkspaceIdAt(i);
            return Hyprland.workspaces.values.some(ws => ws.id === thisWorkspaceId);
        });
    }

    // Occupied workspace updates
    Component.onCompleted: updateWorkspaceOccupied()
    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() {
            root.updateWorkspaceOccupied();
        }
    }
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            root.updateWorkspaceOccupied();
        }
    }
    onGroupStartChanged: updateWorkspaceOccupied()
    onShownCountChanged: updateWorkspaceOccupied()
}
