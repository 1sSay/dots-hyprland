pragma ComponentBehavior: Bound

import QtQuick

Loader {
    id: root

    required property bool shown
    signal dismissed()
    active: false
    anchors.fill: parent

    function sync(): void {
        if (shown) active = true;
        if (!item) return;
        item.show = shown;
        if (shown) item.forceActiveFocus();
        else if (item.reveal === 0) active = false;
    }

    onShownChanged: sync()
    onLoaded: sync()
    Component.onCompleted: if (shown) sync()

    Connections {
        target: root.item

        function onDismiss() {
            root.dismissed();
        }

        function onRevealChanged() {
            if (root.shown || root.item.reveal !== 0) return;
            Qt.callLater(() => {
                if (!root.shown) root.active = false;
            });
        }
    }
}
