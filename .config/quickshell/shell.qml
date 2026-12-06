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
    SystemStats { id: systemStats }
    WeatherService {
        id: weatherService
        settings: settingsStore
    }
    NightLight {
        // Not `nightLight`: Bar declares a property of that name, so passing
        // `nightLight: nightLight` on the delegate would bind it to itself and
        // leave the bar's modules with null.
        id: nightLightService
        settings: settingsStore
    }

    // Notification store: plain snapshots keep inbox rows readable after the
    // notification server drops the original object. Released rows stay in
    // history but lose their action buttons, which could no longer fire.
    property var notifications: []
    property var toasts: []

    // Clipboard history --------------------------------------------------
    // cliphist keeps the data; the shell only asks for a fresh list when the
    // panel opens or after a copy/delete.
    property var clipboardEntries: []

    function parseClipboard(text) {
        var rows = [];
        var lines = String(text).split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i];
            if (line === "")
                continue;
            var tab = line.indexOf("\t");
            var id = tab < 0 ? line : line.substring(0, tab);
            var preview = tab < 0 ? "" : line.substring(tab + 1);
            var image = preview.indexOf("[[ binary data") === 0;
            if (image) {
                preview = preview.replace(/^\[\[ binary data /, "")
                                 .replace(/\]\]$/, "");
                preview = "Image · " + preview;
            }
            rows.push({
                "id": id,
                "preview": preview === "" ? "(empty)" : preview,
                "image": image
            });
        }
        return rows;
    }

    function refreshClipboard() {
        clipLister.running = true;
    }

    function copyClipboard(id) {
        clipAction.command = ["sh", "-c",
            "cliphist decode \"$1\" | wl-copy", "sh", String(id)];
        clipAction.running = true;
    }

    function deleteClipboard(id) {
        clipAction.command = ["cliphist", "delete", String(id)];
        clipAction.running = true;
    }

    function clearClipboard() {
        clipAction.command = ["cliphist", "wipe"];
        clipAction.running = true;
        root.clipboardEntries = [];
    }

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

    // Notification history -------------------------------------------------
    // The inbox is written to Quickshell's data directory so it survives a
    // shell restart. Restored rows have no live server object, so their action
    // buttons are dropped just like notifications released in this session.
    property bool historyReady: false
    property string pendingHistory: ""
    readonly property string historyPath: Quickshell.dataDir + "/notifications.json"

    // Wait for settings.json so a saved "history off" is respected before the
    // old inbox is put back.
    function tryRestoreNotifications() {
        if (!settingsStore.loaded || root.historyReady || root.pendingHistory === "")
            return;
        root.restoreNotifications(root.pendingHistory);
    }

    Connections {
        target: settingsStore
        function onLoadedChanged() { root.tryRestoreNotifications(); }
    }

    function restoreNotifications(raw) {
        if (!settingsStore.notificationHistory) {
            root.historyReady = true;
            return;
        }
        var data = null;
        try {
            data = JSON.parse(String(raw));
        } catch (error) {
            data = null;
        }
        if (!Array.isArray(data)) {
            root.historyReady = true;
            return;
        }
        var restored = [];
        for (var i = 0; i < data.length && restored.length < 40; i++) {
            var item = data[i];
            if (!item || typeof item !== "object")
                continue;
            restored.push({
                // Prefix the id so a restored row can never collide with a
                // live notification that happens to reuse the same number.
                "id": "hist-" + String(item.id !== undefined ? item.id : i),
                "appName": typeof item.appName === "string" ? item.appName : "",
                "appIcon": typeof item.appIcon === "string" ? item.appIcon : "",
                "desktopEntry": typeof item.desktopEntry === "string" ? item.desktopEntry : "",
                "summary": typeof item.summary === "string" ? item.summary : "",
                "body": typeof item.body === "string" ? item.body : "",
                "image": typeof item.image === "string" ? item.image : "",
                "urgency": item.urgency,
                "time": typeof item.time === "number" ? item.time : Date.now(),
                "actions": [],
                "released": true
            });
        }
        root.notifications = restored;
        root.historyReady = true;
    }

    function persistNotifications() {
        if (!root.historyReady || !settingsStore.notificationHistory)
            return;
        historyWriter.path = root.historyPath;
        historyWriter.setText(JSON.stringify(root.notifications));
    }

    onNotificationsChanged: if (root.historyReady) historyTimer.restart()

    Timer {
        id: historyTimer
        interval: 600
        onTriggered: root.persistNotifications()
    }

    FileView {
        id: historyView
        path: root.historyPath
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: {
            root.pendingHistory = text();
            root.tryRestoreNotifications();
        }
        onLoadFailed: root.historyReady = true
    }

    FileView {
        id: historyWriter
        path: root.historyPath
        atomicWrites: true
        watchChanges: false
        printErrors: false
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
            weather: weatherService
            stats: systemStats
            nightLight: nightLightService
            clipboardEntries: root.clipboardEntries
            dismissNotification: function (id) { root.dismissNotification(id); }
            clearNotifications: function () { root.clearNotifications(); }
            invokeNotification: function (id, actionId) {
                root.invokeNotification(id, actionId);
            }
            refreshClipboard: function () { root.refreshClipboard(); }
            copyClipboard: function (id) { root.copyClipboard(id); }
            deleteClipboard: function (id) { root.deleteClipboard(id); }
            clearClipboard: function () { root.clearClipboard(); }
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

    EmojiPanel {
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

    // Clipboard processes ------------------------------------------------
    Process {
        id: clipLister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: root.clipboardEntries = root.parseClipboard(text)
        }
    }

    Process {
        id: clipAction
        onExited: root.refreshClipboard()
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", Quickshell.dataDir]);
        // Watchers are guarded with the [w] trick so pgrep cannot match this
        // very shell command line. Starting them from the autostart config as
        // well keeps history recording when a different panel shell is used;
        // this guard makes sure only one pair is ever running.
        Quickshell.execDetached(["sh", "-c",
            "command -v cliphist >/dev/null 2>&1 || exit 0; "
            + "command -v wl-paste >/dev/null 2>&1 || exit 0; "
            + "pgrep -xf 'wl-paste --type text --watch cliphist store' >/dev/null "
            + "|| (wl-paste --type text --watch cliphist store >/dev/null 2>&1 &); "
            + "pgrep -xf 'wl-paste --type image --watch cliphist store' >/dev/null "
            + "|| (wl-paste --type image --watch cliphist store >/dev/null 2>&1 &)"]);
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

        function panelClipboard() {
            shellState.panelRequested("clipboard");
        }

        function panelWeather() {
            shellState.panelRequested("weather");
        }

        function panelBattery() {
            shellState.panelRequested("battery");
        }

        function panelSystem() {
            shellState.panelRequested("system");
        }

        function emoji() {
            shellState.emojiOpen = !shellState.emojiOpen;
        }

        function nightlight() {
            nightLightService.setEnabled(!nightLightService.enabled);
        }

        function clipboardRefresh() {
            root.refreshClipboard();
        }

        function weatherRefresh() {
            weatherService.refresh();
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
