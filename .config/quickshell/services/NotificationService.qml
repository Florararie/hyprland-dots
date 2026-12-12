import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification inbox, history persistence and toast hand-off.
// Kept separate from shell.qml so the shell root stays about wiring.
Item {
    id: service

    property var shellRef: null
    property var settings: null

    // Plain snapshots keep inbox rows readable after the notification server
    // drops the original object. Released rows stay in history but lose their
    // action buttons, which could no longer fire.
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
            "urgency": service.effectiveUrgency(notification),
            "time": Date.now(),
            "actions": actionList
        };
    }


    // Some clients populate or replace a notification's actions after the
    // Notification object has been delivered. Re-read the live object so the
    // inbox snapshot does not keep a stale (usually empty) action list.
    function updateActions(id) {
        var live = service.trackedNotification(id);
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

        service.notifications = service.notifications.map(function (item) {
            if (item.id !== id)
                return item;
            var copy = {};
            for (var key in item)
                copy[key] = item[key];
            copy.actions = actionList;
            return copy;
        });

        // Toasts are separate snapshots, so refresh them too. Otherwise an
        // action that arrives just after the popup appears never shows there.
        service.toasts = service.toasts.map(function (item) {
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
        if (!service.settings.loaded || service.historyReady || service.pendingHistory === "")
            return;
        service.restoreNotifications(service.pendingHistory);
    }

    Connections {
        target: service.settings
        function onLoadedChanged() { service.tryRestoreNotifications(); }
    }

    // Ends a timed Do Not Disturb once its deadline passes. The timer lives
    // here because ShellState is a bare QtObject with no default property for
    // child objects.
    Timer {
        interval: 1000
        repeat: true
        running: service.shellRef !== null && service.shellRef.dndScheduled
        onTriggered: {
            if (service.shellRef !== null && Date.now() >= service.shellRef.dndUntil)
                service.shellRef.clearDnd();
        }
    }

    function restoreNotifications(raw) {
        if (!service.settings.notificationHistory) {
            service.historyReady = true;
            return;
        }
        var data = null;
        try {
            data = JSON.parse(String(raw));
        } catch (error) {
            data = null;
        }
        if (!Array.isArray(data)) {
            service.historyReady = true;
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
        service.notifications = restored;
        service.historyReady = true;
    }

    function persistNotifications() {
        if (!service.historyReady || !service.settings.notificationHistory)
            return;
        historyWriter.path = service.historyPath;
        historyWriter.setText(JSON.stringify(service.notifications));
    }

    onNotificationsChanged: if (service.historyReady) historyTimer.restart()

    Timer {
        id: historyTimer
        interval: 600
        onTriggered: service.persistNotifications()
    }

    FileView {
        id: historyView
        path: service.historyPath
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: {
            service.pendingHistory = text();
            service.tryRestoreNotifications();
        }
        onLoadFailed: service.historyReady = true
    }

    FileView {
        id: historyWriter
        path: service.historyPath
        atomicWrites: true
        watchChanges: false
        printErrors: false
    }

    function storeNotification(snap) {
        var next = [snap];
        for (var i = 0; i < service.notifications.length; i++) {
            if (service.notifications[i].id !== snap.id)
                next.push(service.notifications[i]);
        }
        while (next.length > 40)
            service.releaseRetention(next.pop().id);
        service.notifications = next;
    }

    // Quickshell destroys a notification as soon as an action is invoked, and
    // the avatar of clients that send image-data (Discord) lives in an image
    // handle owned by that object. Lock the object for as long as its inbox
    // row exists so historical rows keep their sender picture.
    property var retention: ({})

    function retainNotification(notification) {
        service.releaseRetention(notification.id);
        var lock = retentionComponent.createObject(service);
        if (!lock)
            return;
        lock.object = notification;
        service.retention[notification.id] = lock;
    }

    function releaseRetention(id) {
        var lock = service.retention[id];
        if (!lock)
            return;
        delete service.retention[id];
        lock.object = null;
        lock.destroy();
    }

    function releaseAllRetention() {
        for (var id in service.retention)
            service.releaseRetention(id);
    }

    function pushToast(snap) {
        var next = [snap];
        for (var i = 0; i < service.toasts.length; i++) {
            if (service.toasts[i].id !== snap.id)
                next.push(service.toasts[i]);
        }
        while (next.length > Math.max(1, service.settings.toastMaxVisible))
            next.pop();
        service.toasts = next;
    }

    // Hiding a toast only removes the popup. The notification stays in the
    // inbox until the user dismisses it from the panel.
    function removeToast(id) {
        service.toasts = service.toasts.filter(function (toast) {
            return toast.id !== id;
        });
    }

    function expireToast(id) {
        service.removeToast(id);
    }

    function notificationBlocked(notification) {
        var list = service.settings.notificationBlocklist
                ? service.settings.notificationBlocklist.split(",") : [];
        if (list.length > 0) {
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
        }
        return service.effectiveMode(notification) === "block";
    }

    // Per-app rules -------------------------------------------------------
    // notificationRules is one "app = block|quiet" rule per line. Matching is
    // case-insensitive, applies to the app name and desktop entry, and only
    // supports * as a wildcard, so a typo cannot accidentally match a lot.
    function parseNotificationRules() {
        var out = [];
        var value = service.settings && service.settings.notificationRules
                ? service.settings.notificationRules : "";
        var lines = String(value).split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line === "" || line.charAt(0) === "#")
                continue;
            var split = line.indexOf("=");
            if (split < 0)
                continue;
            var pattern = line.substring(0, split).trim();
            var mode = line.substring(split + 1).trim().toLowerCase();
            if (pattern === "" || (mode !== "block" && mode !== "quiet"))
                continue;
            out.push({ "pattern": pattern, "mode": mode });
        }
        return out;
    }

    function ruleMatches(pattern, name) {
        if (!pattern || !name)
            return false;
        var p = pattern.toLowerCase();
        var n = name.toLowerCase();
        if (p.indexOf("*") < 0)
            return p === n;
        var escaped = p.replace(/[.+?^${}()|[\]\\]/g, "\\$&");
        return new RegExp("^" + escaped.replace(/\*/g, ".*") + "$").test(n);
    }

    function ruleFor(notification) {
        var rules = service.parseNotificationRules();
        if (rules.length === 0)
            return "";
        var names = [notification.appName, notification.desktopEntry];
        for (var i = 0; i < rules.length; i++) {
            for (var j = 0; j < names.length; j++) {
                if (service.ruleMatches(rules[i].pattern, names[j]))
                    return rules[i].mode;
            }
        }
        return "";
    }

    // Structured app rules -------------------------------------------------
    // The notifications page stores one card per rule. Exact patterns win over
    // wildcards, and the first match in each pass wins, so "*" as a catch-all
    // can sit at the bottom without swallowing the specific rules above it.
    function appRules() {
        return service.settings && Array.isArray(service.settings.notificationAppRules)
               ? service.settings.notificationAppRules : [];
    }

    function matchesAppRule(rule, notification) {
        if (!rule || !rule.pattern)
            return false;
        return service.ruleMatches(rule.pattern, notification.appName)
                || service.ruleMatches(rule.pattern, notification.desktopEntry);
    }

    function appRuleFor(notification) {
        var rules = service.appRules();
        if (rules.length === 0)
            return null;
        for (var exact = 0; exact < 2; exact++) {
            for (var i = 0; i < rules.length; i++) {
                var wildcard = String(rules[i].pattern).indexOf("*") >= 0;
                if (wildcard !== (exact === 1))
                    continue;
                if (service.matchesAppRule(rules[i], notification))
                    return rules[i];
            }
        }
        return null;
    }

    function isSnoozed(rule) {
        return !!rule && typeof rule.snoozeUntil === "number"
                && rule.snoozeUntil > Date.now();
    }

    function effectiveMode(notification) {
        var rule = service.appRuleFor(notification);
        if (rule)
            return rule.mode;
        var textMode = service.ruleFor(notification);
        return textMode === "" ? "allow" : textMode;
    }

    function effectiveUrgency(notification) {
        var rule = service.appRuleFor(notification);
        if (rule && rule.urgency === "low")
            return NotificationUrgency.Low;
        if (rule && rule.urgency === "critical")
            return NotificationUrgency.Critical;
        if (rule && rule.urgency === "normal")
            return NotificationUrgency.Normal;
        return notification.urgency;
    }

    function playNotificationSound(notification) {
        var rule = service.appRuleFor(notification);
        if (!rule || rule.sound !== "on")
            return;
        var urgent = service.effectiveUrgency(notification) === NotificationUrgency.Critical;
        var dir = "/usr/share/sounds/freedesktop/stereo/";
        soundPlayer.command = ["pw-play", dir + (urgent ? "dialog-warning.oga" : "message.oga")];
        soundPlayer.running = false;
        soundPlayer.running = true;
    }

    Process {
        id: soundPlayer
        running: false
    }

    // Quiet hours ---------------------------------------------------------
    function minutesOfDay(text) {
        var match = /^(\d{1,2}):(\d{2})$/.exec(String(text).trim());
        if (!match)
            return -1;
        var hour = parseInt(match[1]);
        var minute = parseInt(match[2]);
        if (hour > 23 || minute > 59)
            return -1;
        return hour * 60 + minute;
    }

    function quietHoursNow() {
        if (!service.settings || !service.settings.quietHoursEnabled)
            return false;
        var start = service.minutesOfDay(service.settings.quietHoursStart);
        var end = service.minutesOfDay(service.settings.quietHoursEnd);
        if (start < 0 || end < 0 || start === end)
            return false;
        var now = new Date();
        var current = now.getHours() * 60 + now.getMinutes();
        return start < end ? (current >= start && current < end)
                           : (current >= start || current < end);
    }

    function toastAllowed(notification) {
        if (service.shellRef && service.shellRef.dndActive)
            return false;
        var mode = service.effectiveMode(notification);
        if (mode === "quiet" || mode === "block")
            return false;
        if (service.isSnoozed(service.appRuleFor(notification)))
            return false;
        if (service.effectiveUrgency(notification) !== NotificationUrgency.Critical
                && service.quietHoursNow())
            return false;
        return true;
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
        var tracked = service.trackedNotification(id);
        if (tracked)
            tracked.dismiss();

        var present = false;
        service.notifications = service.notifications.filter(function (item) {
            if (item.id === id)
                present = true;
            return item.id !== id;
        });
        service.removeToast(id);
        service.releaseRetention(id);
        if (present && service.shellRef)
            service.shellRef.unread = Math.max(0, service.shellRef.unread - 1);
    }

    function clearNotifications() {
        var tracked = notificationServer.trackedNotifications.values.slice();
        for (var i = 0; i < tracked.length; i++)
            tracked[i].dismiss();

        service.notifications = [];
        service.toasts = [];
        service.releaseAllRetention();
        service.shellRef.unread = 0;
    }

    // Invoke an action on the live server object. Quickshell destroys the
    // notification as soon as the action runs, so the matching popup is
    // removed first and the inbox row is left for onValuesChanged to mark as
    // released. An empty/unknown action falls back to "default": desktop
    // entries such as Vencord's updater only send a default action.
    function invokeNotification(id, actionId) {
        var tracked = service.trackedNotification(id);
        service.removeToast(id);
        if (!tracked)
            return;

        var wanted = actionId && actionId !== "" ? actionId : "default";
        var fallback = null;
        var actions = tracked.actions ? tracked.actions : [];
        for (var i = 0; i < actions.length; i++) {
            if (actions[i].identifier === "default")
                fallback = actions[i];
            if (actions[i].identifier === wanted) {
                actions[i].invoke();
                return;
            }
        }
        if (fallback)
            fallback.invoke();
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
            if (service.notificationBlocked(notification)) {
                notification.tracked = false;
                return;
            }

            // Required for the server to keep the notification alive so its
            // actions can be invoked later from the inbox.
            notification.tracked = true;
            service.retainNotification(notification);
            service.shellRef.unread += 1;

            var snap = service.snapshot(notification);
            service.storeNotification(snap);
            if (service.toastAllowed(notification)) {
                service.pushToast(snap);
                service.playNotificationSound(notification);
            }

            notification.actionsChanged.connect(function () {
                service.updateActions(notification.id);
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

            service.notifications = service.notifications.map(function (item) {
                if (live[item.id] === true || item.released === true)
                    return item;
                var copy = {};
                for (var key in item)
                    copy[key] = item[key];
                copy.released = true;
                copy.actions = [];
                return copy;
            });
            service.toasts = service.toasts.filter(function (item) {
                return live[item.id] === true;
            });
        }
    }

}
