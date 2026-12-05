import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

ShellRoot {
    id: root

    ShellState { id: shellState }
    SettingsStore { id: settingsStore }
    MediaController { id: mediaController }
    HyprlandBridge { id: hyprlandBridge }

    // Notification store: plain snapshots keep inbox rows readable after the
    // notification server drops the original object. Released rows stay in
    // history but lose their action buttons, which could no longer fire.
    property var notifications: []
    property var toasts: []

    function snapshot(notification) {
        var actionList = [];
        var actions = notification.actions ? notification.actions : [];
        for (var i = 0; i < actions.length; i++) {
            actionList.push({
                "id": actions[i].identifier,
                "label": actions[i].text
            });
        }

        return {
            "id": notification.id,
            "appName": notification.appName ? notification.appName : "",
            "appIcon": notification.appIcon ? notification.appIcon : "",
            "desktopEntry": notification.desktopEntry ? notification.desktopEntry : "",
            "summary": notification.summary ? notification.summary : "",
            "body": notification.body ? notification.body : "",
            "image": notification.image ? notification.image : "",
            "urgency": notification.urgency,
            "time": Date.now(),
            "actions": actionList
        };
    }


    // Some clients populate or replace a notification's actions after the
    // Notification object has been delivered. Re-read the live object so the
    // inbox snapshot does not keep a stale (usually empty) action list.
    function updateActions(id) {
        var live = root.trackedNotification(id);
        if (!live)
            return;

        var actionList = [];
        var actions = live.actions ? live.actions : [];
        for (var i = 0; i < actions.length; i++) {
            actionList.push({
                "id": actions[i].identifier,
                "label": actions[i].text
            });
        }

        root.notifications = root.notifications.map(function (item) {
            if (item.id !== id)
                return item;
            var copy = {};
            for (var key in item)
                copy[key] = item[key];
            copy.actions = actionList;
            return copy;
        });
    }

    function storeNotification(snap) {
        var next = [snap];
        for (var i = 0; i < root.notifications.length; i++) {
            if (root.notifications[i].id !== snap.id)
                next.push(root.notifications[i]);
        }
        while (next.length > 40)
            root.releaseRetention(next.pop().id);
        root.notifications = next;
    }

    // Quickshell destroys a notification as soon as an action is invoked, and
    // the avatar of clients that send image-data (Discord) lives in an image
    // handle owned by that object. Lock the object for as long as its inbox
    // row exists so historical rows keep their sender picture.
    property var retention: ({})

    function retainNotification(notification) {
        root.releaseRetention(notification.id);
        var lock = retentionComponent.createObject(root);
        if (!lock)
            return;
        lock.object = notification;
        root.retention[notification.id] = lock;
    }

    function releaseRetention(id) {
        var lock = root.retention[id];
        if (!lock)
            return;
        delete root.retention[id];
        lock.object = null;
        lock.destroy();
    }

    function releaseAllRetention() {
        for (var id in root.retention)
            root.releaseRetention(id);
    }

    function pushToast(snap) {
        var next = [snap];
        for (var i = 0; i < root.toasts.length; i++) {
            if (root.toasts[i].id !== snap.id)
                next.push(root.toasts[i]);
        }
        while (next.length > Math.max(1, settingsStore.toastMaxVisible))
            next.pop();
        root.toasts = next;
    }

    // Hiding a toast only removes the popup. The notification stays in the
    // inbox until the user dismisses it from the panel.
    function removeToast(id) {
        root.toasts = root.toasts.filter(function (toast) {
            return toast.id !== id;
        });
    }

    function expireToast(id) {
        root.removeToast(id);
    }

    function notificationBlocked(notification) {
        var list = settingsStore.notificationBlocklist
                ? settingsStore.notificationBlocklist.split(",") : [];
        if (list.length === 0)
            return false;
        var names = [notification.appName, notification.desktopEntry];
        for (var i = 0; i < list.length; i++) {
            var entry = list[i].trim().toLowerCase();
            if (entry === "")
                continue;
            for (var j = 0; j < names.length; j++) {
                if (names[j] && names[j].toLowerCase() === entry)
                    return true;
            }
        }
        return false;
    }

    function trackedNotification(id) {
        var tracked = notificationServer.trackedNotifications.values;
        for (var i = 0; i < tracked.length; i++) {
            if (tracked[i].id === id)
                return tracked[i];
        }
        return null;
    }

    function dismissNotification(id) {
        var tracked = root.trackedNotification(id);
        if (tracked)
            tracked.dismiss();

        root.notifications = root.notifications.filter(function (item) {
            return item.id !== id;
        });
        root.removeToast(id);
        root.releaseRetention(id);
    }

    function clearNotifications() {
        var tracked = notificationServer.trackedNotifications.values.slice();
        for (var i = 0; i < tracked.length; i++)
            tracked[i].dismiss();

        root.notifications = [];
        root.toasts = [];
        root.releaseAllRetention();
        shellState.unread = 0;
    }

    function invokeNotification(id, actionId) {
        var tracked = root.trackedNotification(id);
        if (!tracked)
            return;

        var actions = tracked.actions ? tracked.actions : [];
        for (var i = 0; i < actions.length; i++) {
            if (actions[i].identifier === actionId) {
                actions[i].invoke();
                return;
            }
        }
    }

    Component {
        id: retentionComponent

        RetainableLock {}
    }

    NotificationServer {
        id: notificationServer
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        actionIconsSupported: true

        onNotification: function (notification) {
            if (root.notificationBlocked(notification)) {
                notification.tracked = false;
                return;
            }

            // Required for the server to keep the notification alive so its
            // actions can be invoked later from the inbox.
            notification.tracked = true;
            root.retainNotification(notification);
            shellState.unread += 1;

            var snap = root.snapshot(notification);
            root.storeNotification(snap);
            if (!shellState.dnd)
                root.pushToast(snap);

            notification.actionsChanged.connect(function () {
                root.updateActions(notification.id);
            });
        }
    }

    // Keep released notifications in the inbox, but strip their actions so
    // nothing looks clickable after the server has dropped the original.
    // Toasts still disappear when their notification is gone.
    Connections {
        target: notificationServer.trackedNotifications

        function onValuesChanged() {
            var live = {};
            var tracked = notificationServer.trackedNotifications.values;
            for (var i = 0; i < tracked.length; i++)
                live[tracked[i].id] = true;

            root.notifications = root.notifications.map(function (item) {
                if (live[item.id] === true || item.released === true)
                    return item;
                var copy = {};
                for (var key in item)
                    copy[key] = item[key];
                copy.released = true;
                copy.actions = [];
                return copy;
            });
            root.toasts = root.toasts.filter(function (item) {
                return live[item.id] === true;
            });
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Bar {
            property var modelData
            screen: modelData
            state: shellState
            settings: settingsStore
            media: mediaController
            bridge: hyprlandBridge
            notifications: root.notifications
            dismissNotification: function (id) { root.dismissNotification(id); }
            clearNotifications: function () { root.clearNotifications(); }
            invokeNotification: function (id, actionId) {
                root.invokeNotification(id, actionId);
            }
        }
    }

    Osd {
        id: osdWindow
        settings: settingsStore
    }

    NotificationToasts {
        toasts: root.toasts
        toastTimeout: settingsStore.toastTimeout
        toastPosition: settingsStore.toastPosition
        showImages: settingsStore.toastImages
        dismissToast: function (id) { root.dismissNotification(id); }
        expireToast: function (id) { root.expireToast(id); }
    }

    Launcher {
        state: shellState
        settings: settingsStore
    }

    PowerMenu {
        state: shellState
        settings: settingsStore
    }

    SettingsPanel {
        settings: settingsStore
        state: shellState
    }

    WallpaperMenu {
        state: shellState
        settings: settingsStore
    }

    ScreenshotMenu {
        state: shellState
        settings: settingsStore
    }

    // IPC -----------------------------------------------------------------
    IpcHandler {
        target: "shell"

        function settingsPanel() {
            shellState.settingsOpen = !shellState.settingsOpen;
        }

        function launcher() {
            shellState.launcherOpen = !shellState.launcherOpen;
        }

        function power() {
            shellState.powerOpen = !shellState.powerOpen;
        }

        function wallpaper() {
            shellState.wallpaperOpen = !shellState.wallpaperOpen;
        }

        function screenshot() {
            shellState.screenshotOpen = !shellState.screenshotOpen;
        }

        function dnd() {
            shellState.dnd = !shellState.dnd;
        }

        function volumeOsd() {
            osdWindow.preview("volume");
        }

        function micOsd() {
            osdWindow.preview("mic");
        }

        function brightnessOsd() {
            osdWindow.showBrightness();
        }

        function osd(kind: string) {
            if (kind === "brightness")
                osdWindow.showBrightness();
            else
                osdWindow.preview(kind);
        }

        function panelDashboard() {
            shellState.panelRequested("dashboard");
        }

        function panelVolume() {
            shellState.panelRequested("volume");
        }

        function panelMedia() {
            shellState.panelRequested("media");
        }

        function panelNetwork() {
            shellState.panelRequested("network");
        }

        function panelBluetooth() {
            shellState.panelRequested("bluetooth");
        }

        function panelClock() {
            shellState.panelRequested("clock");
        }

        function panelNotifications() {
            shellState.panelRequested("notifications");
        }
        function panelClose() {
            shellState.panelRequested("");
        }

        function clearNotifications() {
            root.clearNotifications();
        }


        function reload() {
            Quickshell.reload(false);
        }

        function workspace(id: int) {
            hyprlandBridge.workspace(id);
        }

        function workspaceCycle(delta: int) {
            hyprlandBridge.workspaceRelative(delta);
        }

    }

    IpcHandler {
        target: "media"

        function playPause() {
            mediaController.toggle();
        }

        function next() {
            mediaController.next();
        }

        function previous() {
            mediaController.previous();
        }

        function cycle() {
            mediaController.cycle(1);
        }
    }
}
