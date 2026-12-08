pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.overlay
import qs.modules.ii.overlay.crosshair
import qs.modules.ii.overlay.floatingImage
import qs.modules.ii.overlay.fpsLimiter
import qs.modules.ii.overlay.notes
import qs.modules.ii.overlay.recorder
import qs.modules.ii.overlay.resources as OverlayResources
import qs.modules.ii.overlay.volumeMixer

Item {
    id: root

    required property var runOnDesktop
    property int selected: 5
    readonly property var tools: OverlayContext.availableWidgets
    readonly property var tool: tools[selected]
    readonly property var names: ["Прицел", "Лимит FPS", "Плавающее изображение", "Запись экрана", "Графики ресурсов", "Заметки", "Микшер"]
    readonly property bool pinned: (Persistent.states.overlay[root.tool.identifier]?.pinned ?? false)
        && Persistent.states.overlay.open.includes(root.tool.identifier)

    function togglePin() {
        const id = root.tool.identifier;
        const state = Persistent.states.overlay[id];
        state.pinned = !root.pinned;
        if (state.pinned && !Persistent.states.overlay.open.includes(id))
            Persistent.states.overlay.open.push(id);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: root.tools

                WorkspaceIconButton {
                    required property int index
                    required property var modelData
                    symbol: modelData.materialSymbol
                    label: root.names[index]
                    toggled: root.selected === index
                    onClicked: root.selected = index
                }
            }

            Item { Layout.fillWidth: true }

            WorkspaceIconButton {
                symbol: "keep"
                label: root.pinned ? "Убрать с обычных столов" : "Закрепить на обычных столах"
                toggled: root.pinned
                onClicked: root.togglePin()
            }
        }

        Loader {
            id: toolLoader
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: [crosshair, fps, picture, recorder, resources, notes, mixer][root.selected]
        }
    }

    Component { id: crosshair; Crosshair { embedded: true; modelData: root.tool } }
    Component { id: fps; FpsLimiter { embedded: true; modelData: root.tool } }
    Component { id: picture; FloatingImage { embedded: true; modelData: root.tool } }
    Component { id: recorder; Recorder { embedded: true; modelData: root.tool; runOnDesktop: root.runOnDesktop } }
    Component { id: resources; OverlayResources.Resources { embedded: true; modelData: root.tool } }
    Component { id: notes; Notes { embedded: true; modelData: root.tool } }
    Component { id: mixer; VolumeMixer { embedded: true; modelData: root.tool } }
}
