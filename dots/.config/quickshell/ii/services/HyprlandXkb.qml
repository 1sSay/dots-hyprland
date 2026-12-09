pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.modules.common

Singleton {
    id: root

    property list<string> layoutCodes: []
    property string currentLayoutName: ""
    property int currentLayoutIndex: -1
    readonly property string currentLayoutCode: layoutCodes[currentLayoutIndex] ?? ""
    property string lastKeyboard: ""

    function cycleLayout(): void {
        if (layoutCodes.length < 2 || currentLayoutIndex < 0 || switchLayout.running)
            return;
        const nextIndex = (currentLayoutIndex + 1) % layoutCodes.length;
        switchLayout.command = ["hyprctl", "switchxkblayout", "all", String(nextIndex)];
        switchLayout.running = true;
    }

    Process {
        id: switchLayout
        onExited: refreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: 35
        onTriggered: {
            if (fetchLayouts.running)
                restart();
            else
                fetchLayouts.running = true;
        }
    }

    Process {
        id: fetchLayouts
        running: true
        command: ["hyprctl", "-j", "devices"]

        stdout: StdioCollector {
            onStreamFinished: {
                let keyboards;
                try {
                    keyboards = JSON.parse(text).keyboards ?? [];
                } catch (error) {
                    return;
                }
                const keyboard = keyboards.find(kb => kb.name === root.lastKeyboard)
                    ?? keyboards.find(kb => kb.main) ?? keyboards[0];
                const previousIndex = root.currentLayoutIndex;
                root.layoutCodes = (keyboard?.layout || "").split(",").filter(Boolean);
                root.currentLayoutName = keyboard?.active_keymap ?? "";
                root.currentLayoutIndex = keyboard?.active_layout_index ?? -1;

                if (previousIndex >= 0 && root.currentLayoutIndex !== previousIndex && root.currentLayoutName)
                    Config.options.osk.layout = root.currentLayoutName.split(" (")[0];
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                root.lastKeyboard = event.data.split(",", 1)[0];
                refreshTimer.restart();
            } else if (event.name === "configreloaded") {
                root.lastKeyboard = "";
                refreshTimer.restart();
            }
        }
    }
}
