pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

/**
 * Provides extra features not in Quickshell.Services.Notifications:
 *  - Persistent storage
 *  - Popup notifications, with timeout
 *  - Notification groups by app
 */
Singleton {
	id: root
    component Notif: QtObject {
        id: wrapper
        required property int notificationId // Could just be `id` but it conflicts with the default prop in QtObject
        property Notification notification
        property list<var> actions: notification?.actions.map((action) => ({
            "identifier": action.identifier,
            "text": action.text,
        })) ?? []
        property bool popup: false
        property bool isTransient: notification?.hints?.transient ?? false
        property string appIcon: notification?.appIcon ?? receivedSnapshot?.appIcon ?? ""
        property string appName: notification?.appName ?? receivedSnapshot?.appName ?? ""
        property string body: notification?.body ?? receivedSnapshot?.body ?? ""
        property string image: notification?.image ?? receivedSnapshot?.image ?? ""
        property string summary: notification?.summary ?? receivedSnapshot?.summary ?? ""
        property double time
        property string urgency: notification?.urgency.toString() ?? receivedSnapshot?.urgency ?? "normal"
        property Timer timer
        property bool unread: false
        property var receivedSnapshot

        onNotificationChanged: {
            if (notification === null)
                root.discardNotification(notificationId);
        }
    }

    function persistentImage(source) {
        return source && !source.startsWith("image://qsimage/") ? source : "";
    }

    function notifToJSON(notif) {
        return {
            "notificationId": notif.notificationId,
            "actions": notif.actions,
            "appIcon": persistentImage(notif.appIcon),
            "appName": notif.appName,
            "body": notif.body,
            "image": persistentImage(notif.image),
            "summary": notif.summary,
            "time": notif.time,
            "urgency": notif.urgency,
        }
    }
    function notifToString(notif) {
        return JSON.stringify(notifToJSON(notif), null, 2);
    }

    component NotifTimer: Timer {
        required property int notificationId
        interval: 7000
        running: true
        onTriggered: () => {
            const index = root.list.findIndex((notif) => notif.notificationId === notificationId);
            const notifObject = root.list[index];
            print("[Notifications] Notification timer triggered for ID: " + notificationId + ", transient: " + notifObject?.isTransient);
            if (notifObject?.isTransient) {
                root.discardNotification(notificationId);
            } else {
                root.timeoutNotification(notificationId);
                destroy();
            }
        }
    }

    property bool silent: false
    readonly property int unread: list.filter(notif => notif.unread).length
    property var filePath: Directories.notificationsPath
    property list<Notif> list: []
    property var archive: []
    readonly property int retentionMs: 24 * 60 * 60 * 1000
    property bool storageReady: false

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.archiveExpired()
    }
    property var popupList: list.filter((notif) => notif.popup);
    property bool popupInhibited: (GlobalStates?.sidebarRightOpen ?? false) || silent
    Component {
        id: notifComponent
        Notif {}
    }
    Component {
        id: notifTimerComponent
        NotifTimer {}
    }

    function save() {
        if (!storageReady) return;
        const active = list.filter(notif => !notif.isTransient).map(notifToJSON);
        notifFileView.setText(JSON.stringify([...active, ...archive]));
    }

    function appNameListForGroups(groups) {
        return Object.keys(groups).sort((a, b) => {
            // Sort by time, descending
            return groups[b].time - groups[a].time;
        });
    }

    function groupsForList(list) {
        const groups = Object.create(null);
        list.forEach((notif) => {
            if (!groups[notif.appName]) {
                groups[notif.appName] = {
                    appName: notif.appName ?? "",
                    appIcon: root.persistentImage(notif.appIcon),
                    notifications: [],
                    time: 0
                };
            }
            groups[notif.appName].notifications.push(notif);
            // Always set to the latest time in the group
            groups[notif.appName].time = Math.max(groups[notif.appName].time, notif.time);
        });
        return groups;
    }

    property var groupsByAppName: groupsForList(root.list)
    property var popupGroupsByAppName: groupsForList(root.popupList)
    property list<string> appNameList: appNameListForGroups(root.groupsByAppName)
    property list<string> popupAppNameList: appNameListForGroups(root.popupGroupsByAppName)

    // Quickshell's notification IDs starts at 1 on each run, while saved notifications
    // can already contain higher IDs. This is for avoiding id collisions
    property int idOffset
    signal initDone();
    signal notify(notification: var);
    signal discard(id: int);
    signal discardAll();
    signal timeout(id: var);

	NotificationServer {
        id: notifServer
        // actionIconsSupported: true
        actionsSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: (notification) => {
            notification.tracked = true
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now(),
            });
            newNotifObject.receivedSnapshot = Object.assign(root.notifToJSON(newNotifObject), { transient: newNotifObject.isTransient });
            root.list = [...root.list, newNotifObject];

            // Popup
            if (!root.popupInhibited) {
                newNotifObject.popup = true;
                if (notification.expireTimeout != 0) {
                    newNotifObject.timer = notifTimerComponent.createObject(root, {
                        "notificationId": newNotifObject.notificationId,
                        "interval": notification.expireTimeout < 0 ? (Config?.options.notifications.timeout ?? 7000) : notification.expireTimeout,
                    });
                }
                newNotifObject.unread = true;
            }
            root.notify(newNotifObject);
            // console.log(notifToString(newNotifObject));
            root.save();
        }
    }

    function markAllRead() {
        list.forEach(notif => notif.unread = false);
    }

    function retire(notifications) {
        if (!notifications.length) return;
        const ids = new Set(notifications.map(notif => notif.notificationId));
        const archived = notifications.filter(notif => !(notif.receivedSnapshot?.transient ?? notif.isTransient))
            .map(notif => {
                const snapshot = !notif.notification && notif.receivedSnapshot ? notif.receivedSnapshot : notifToJSON(notif);
                return Object.assign({}, snapshot, { actions: [], archived: true });
            });

        list = list.filter(notif => !ids.has(notif.notificationId));
        archive = [...archived, ...archive].sort((a, b) => b.time - a.time);
        save();

        for (const notif of notifications) {
            notif.timer?.destroy();
            notif.notification?.dismiss();
            // List delegates still read the wrapper while their removal animates.
            notif.destroy(1000);
        }
    }

    function archiveExpired(now = Date.now()) {
        const expired = list.filter(notif => now - notif.time >= retentionMs);
        retire(expired);
        expired.forEach(notif => root.discard(notif.notificationId));
    }

    function discardNotification(id) {
        const notif = list.find(entry => entry.notificationId === id);
        if (!notif) return;
        retire([notif]);
        root.discard(id);
    }

    function discardAllNotifications() {
        retire(list.slice());
        root.discardAll();
    }

    function cancelTimeout(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null)
            root.list[index].timer?.stop();
    }

    function timeoutNotification(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null)
            root.list[index].popup = false;
        root.timeout(id);
    }

    function timeoutAll() {
        root.popupList.forEach((notif) => {
            root.timeout(notif.notificationId);
        })
        root.popupList.forEach((notif) => {
            notif.popup = false;
        });
    }

    function attemptInvokeAction(id, notifIdentifier) {
        console.log("[Notifications] Attempting to invoke action with identifier: " + notifIdentifier + " for notification ID: " + id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif.id + root.idOffset === id);
        console.log("Notification server index: " + notifServerIndex);
        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            const action = notifServerNotif.actions.find((action) => action.identifier === notifIdentifier);
            // console.log("Action found: " + JSON.stringify(action));
            action?.invoke()
        } 
        else {
            console.log("Notification not found in server: " + id)
        }
        root.discardNotification(id);
    }

    FileView {
        id: notifFileView
        path: Qt.resolvedUrl(root.filePath)
        blockLoading: true
        atomicWrites: true

        onLoaded: {
            if (root.storageReady) return;
            let stored;
            try {
                stored = JSON.parse(text());
                if (!Array.isArray(stored)) throw new Error("Expected an array");
            } catch (error) {
                console.warn("[Notifications] Could not read history:", error);
                return;
            }

            root.archive = stored.filter(notif => notif.archived).sort((a, b) => b.time - a.time);
            root.list = stored.filter(notif => !notif.archived).map(notif =>
                notifComponent.createObject(root, {
                    notificationId: notif.notificationId,
                    actions: [],
                    appIcon: root.persistentImage(notif.appIcon),
                    appName: notif.appName ?? "",
                    body: notif.body ?? "",
                    image: root.persistentImage(notif.image),
                    summary: notif.summary ?? "",
                    time: notif.time,
                    urgency: notif.urgency
                }));
            root.idOffset = stored.reduce((max, notif) => Math.max(max, notif.notificationId), 0);
            root.storageReady = true;
            root.archiveExpired();
            root.initDone();
        }

        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                root.storageReady = true;
                root.initDone();
            } else {
                console.warn("[Notifications] Error loading history:", error);
            }
        }
    }

    Component.onCompleted: notifFileView.text()
}
