import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import "./core/Actions.js" as Actions
import "./core"
import "./services"
import "./bar"
import "./panels"
import "./settings"

ShellRoot {
    id: root

    Binding {
        target: Theme
        property: "panelOpacity"
        value: settingsStore.panelOpacity
    }

    ShellState { id: shellState }
    SettingsStore { id: settingsStore }
    SecretsStore { id: secretsStore }
    MediaController { id: mediaController }
    HyprlandBridge { id: hyprlandBridge }
    // BlueZ pairing/service prompts. The Python helper registers the agent;
    // this item carries its prompts to the overlay below.
    BluetoothAgent { id: bluetoothAgent }
    SystemStats { id: systemStats }
    WeatherService {
        id: weatherService
        settings: settingsStore
        secrets: secretsStore
    }
    NightLight {
        // Not `nightLight`: Bar declares a property of that name, so passing
        // `nightLight: nightLight` on the delegate would bind it to itself and
        // leave the bar's modules with null.
        id: nightLightService
        settings: settingsStore
    }

    NotificationService {
        id: notificationService
        shellRef: shellState
        settings: settingsStore
    }

    EventBus { id: eventBus }

    ClipboardService {
        id: clipboardService
        settings: settingsStore
    }

    // Shared scanner leases: the reconnect ladder and the Network panel can
    // both scan without one switching the radio off under the other.
    WifiScanner { id: wifiScanner }

    // IWD does not scan periodically here, so wake this shell's Wi-Fi back up
    // without the Network panel having to be opened.
    NetworkAutoConnect {
        id: networkAutoConnect
        scanner: wifiScanner
    }

    // Secrets migration --------------------------------------------------
    // Older settings.json files kept weatherApiKey in plain sight. Move it
    // once the secret store has loaded, then rewrite settings.json without it.
    Connections {
        target: settingsStore
        function onLoadedChanged() { root.migrateSecrets(); }
    }

    Connections {
        target: secretsStore
        function onLoadedChanged() { root.migrateSecrets(); }
    }

    // Actions -------------------------------------------------------------
    // `shell action <name>` is the single entry point for keybinds. The name
    // is resolved against Actions.js so it matches the power menu exactly.
    function runAction(name) {
        var power = Actions.power(name, settingsStore.powerCustomActions);
        if (power) {
            Quickshell.execDetached(["bash", "-c",
                Actions.fullCommand(power, settingsStore)]);
            return true;
        }
        var media = Actions.media(name);
        if (media) {
            if (typeof mediaController[media.method] === "function")
                mediaController[media.method]();
            return true;
        }
        return false;
    }

    function migrateSecrets() {
        if (!settingsStore.loaded || !secretsStore.loaded)
            return;
        var legacy = String(settingsStore.weatherApiKey || "").trim();
        if (legacy === "")
            return;
        if (secretsStore.weatherApiKey === "")
            secretsStore.setValue("weatherApiKey", legacy);
        secretsStore.save();
        settingsStore.weatherApiKey = "";
        settingsStore.save();
    }

    // Event bus wiring ----------------------------------------------------
    // One Connections block per source keeps the event list easy to scan.
    // Events are one-way notifications; commands still go through IpcHandler.
    Connections {
        target: mediaController

        function onTitleChanged() { eventBus.emit("media.changed", mediaSnapshot()); }
        function onArtistChanged() { eventBus.emit("media.changed", mediaSnapshot()); }
        function onAnyPlayingChanged() { eventBus.emit("media.changed", mediaSnapshot()); }
        function onSourceChanged() { eventBus.emit("media.changed", mediaSnapshot()); }
    }

    function mediaSnapshot() {
        return {
            "playing": mediaController.anyPlaying,
            "title": mediaController.title,
            "artist": mediaController.artist,
            "identity": mediaController.identity,
            "hasPlayer": mediaController.hasPlayer
        };
    }

    Connections {
        target: notificationService
        function onNotificationsChanged() {
            eventBus.emit("notifications.changed", {
                "count": notificationService.notifications.length,
                "toasts": notificationService.toasts.length,
                "unread": shellState.unread
            });
        }
    }

    Connections {
        target: shellState

        function onDndChanged() { eventBus.emit("dnd.changed", dndSnapshot()); }
        function onDndScheduledChanged() { eventBus.emit("dnd.changed", dndSnapshot()); }
        function onDndUntilChanged() { eventBus.emit("dnd.changed", dndSnapshot()); }
        function onOpenPanelChanged() {
            eventBus.emit("panel.changed", { "panel": shellState.openPanel });
        }
    }

    function dndSnapshot() {
        return {
            "active": shellState.dndActive,
            "timed": shellState.dndScheduled,
            "until": shellState.dndScheduled
                     ? new Date(shellState.dndUntil).toISOString() : ""
        };
    }

    Connections {
        target: nightLightService
        function onEnabledChanged() { eventBus.emit("nightlight.changed", nightLightSnapshot()); }
        function onTemperatureChanged() { eventBus.emit("nightlight.changed", nightLightSnapshot()); }
    }

    function nightLightSnapshot() {
        return {
            "enabled": nightLightService.enabled,
            "temperature": nightLightService.temperature
        };
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            var workspace = Hyprland.focusedWorkspace;
            eventBus.emit("workspace.changed", {
                "id": workspace ? workspace.id : 0,
                "name": workspace ? workspace.name : ""
            });
        }
    }

    // Notification store: plain snapshots keep inbox rows readable after the
    // notification server drops the original object. Released rows stay in
    // history but lose their action buttons, which could no longer fire.

    // Popouts accepted by `shell panel <name>`. Kept in one place so the IPC
    // query and the open verb cannot drift apart.
    readonly property var panelNames: ["dashboard", "volume", "media", "network",
                                       "bluetooth", "clock", "notifications",
                                       "clipboard", "weather", "battery", "system"]

    Variants {
        model: Quickshell.screens

        delegate: Bar {
            property var modelData
            screen: modelData
            state: shellState
            settings: settingsStore
            media: mediaController
            bridge: hyprlandBridge
            notificationSvc: notificationService
            weather: weatherService
            stats: systemStats
            nightLight: nightLightService
            clipboard: clipboardService
            wifiScanner: wifiScanner
        }
    }

    Osd {
        id: osdWindow
        settings: settingsStore
    }

    BluetoothAuthPrompt {
        authRequest: bluetoothAgent.prompt
        respond: function (id, accepted, value) {
            bluetoothAgent.respond(id, accepted, value);
        }
        dismissDisplay: function () { bluetoothAgent.dismissDisplay(); }
    }

    NotificationToasts {
        toasts: notificationService.toasts
        toastTimeout: settingsStore.toastTimeout
        toastPosition: settingsStore.toastPosition
        showImages: settingsStore.toastImages
        dismissToast: function (id) {
            notificationService.dismissNotification(id);
        }
        expireToast: function (id) {
            notificationService.removeToast(id);
        }
        invokeAction: function (id, actionId) {
            notificationService.invokeNotification(id, actionId);
        }
    }

    Launcher {
        state: shellState
        settings: settingsStore
        onSettingRequested: function (page, key) {
            settingsPanel.deepLinkAndOpen(page, key);
        }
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
        id: settingsPanel
        settings: settingsStore
        secrets: secretsStore
        state: shellState
        notificationService: notificationService
    }

    WallpaperMenu {
        state: shellState
        settings: settingsStore
    }

    ScreenshotMenu {
        id: screenshotMenu
        state: shellState
        settings: settingsStore
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", Quickshell.dataDir]);
        // Both stores may already be loaded (blocking file reads), so do not
        // rely on the loadedChanged connections alone.
        root.migrateSecrets();
    }

    // IPC -----------------------------------------------------------------
    IpcHandler {
        target: "shell"

        function settingsPanel() {
            shellState.settingsOpen = !shellState.settingsOpen;
        }

        // Deep link for scripts: open Settings on one catalog key, e.g.
        // `qs ipc call shell openSetting weather weatherUnits`.
        function openSetting(page: string, key: string): bool {
            return settingsPanel.deepLinkAndOpen(page, key);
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

        // Per-call capture without the menu: mode, format (png or jpeg),
        // JPEG quality 1-100 and delay 0-30 s. Returns the saved path, or an
        // empty string when an option is invalid.
        function capture(mode: string, format: string, quality: int,
                         delay: int): string {
            return screenshotMenu.requestCapture(mode, format, quality, delay);
        }

        function dnd() {
            shellState.toggleDnd();
        }

        function dndFor(minutes: int) {
            shellState.dndFor(minutes);
        }

        function dndClear() {
            shellState.clearDnd();
        }

        function events(): string {
            return eventBus.recentJson();
        }

        function eventSocket(): string {
            return eventBus.publicSocketPath;
        }

        // Query verbs. Toggles keep their old names; these read state without
        // changing it, and return compact JSON for shell scripts.
        function state(): string {
            var workspace = Hyprland.focusedWorkspace;
            return JSON.stringify({
                "panel": shellState.openPanel,
                "overlays": {
                    "launcher": shellState.launcherOpen,
                    "power": shellState.powerOpen,
                    "settings": shellState.settingsOpen,
                    "wallpaper": shellState.wallpaperOpen,
                    "screenshot": shellState.screenshotOpen,
                    "emoji": shellState.emojiOpen
                },
                "dnd": dndSnapshot(),
                "unread": shellState.unread,
                "notifications": notificationService.notifications.length,
                "media": mediaSnapshot(),
                "workspace": workspace
                             ? { "id": workspace.id, "name": workspace.name } : null,
                "nightLight": nightLightSnapshot(),
                "eventSocket": eventBus.publicSocketPath
            });
        }

        function panels(): string {
            return JSON.stringify(root.panelNames);
        }

        // Empty name closes the open popout; unknown names are rejected.
        function panel(name: string): bool {
            if (name === "") {
                shellState.panelRequested("");
                return true;
            }
            if (root.panelNames.indexOf(name) < 0)
                return false;
            shellState.panelRequested(name);
            return true;
        }

        function osd(kind: string): bool {
            if (kind === "brightness") {
                osdWindow.showBrightness();
                return true;
            }
            if (kind !== "volume" && kind !== "mic")
                return false;
            osdWindow.preview(kind);
            return true;
        }

        function nightlight() {
            nightLightService.setEnabled(!nightLightService.enabled);
        }

        function reload() {
            Quickshell.reload(false);
        }

        function actions(): string {
            return JSON.stringify(Actions.all(settingsStore.powerCustomActions));
        }

        function action(name: string): bool {
            return root.runAction(name);
        }

        function workspace(id: int) {
            hyprlandBridge.workspace(id);
        }

        function workspaceCycle(delta: int) {
            hyprlandBridge.workspaceRelative(delta);
        }

    }

    IpcHandler {
        target: "notifications"

        function count(): int {
            return notificationService.notifications.length;
        }

        function list(): string {
            var rows = [];
            for (var i = 0; i < notificationService.notifications.length; i++) {
                var item = notificationService.notifications[i];
                rows.push({
                    "id": item.id,
                    "appName": item.appName,
                    "summary": item.summary,
                    "time": item.time,
                    "released": item.released === true
                });
            }
            return JSON.stringify(rows);
        }

        function dnd(): string {
            return JSON.stringify(dndSnapshot());
        }

        function dndFor(minutes: int) {
            shellState.dndFor(minutes);
        }

        function clear() {
            notificationService.clearNotifications();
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
