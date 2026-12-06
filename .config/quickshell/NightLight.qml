import QtQuick
import Quickshell
import Quickshell.Io

// Night light through Hyprland's hyprsunset daemon. The temperature is applied
// over hyprctl; when no daemon is listening the first call fails, so the daemon
// is started once and the call retried. `identity` lifts the tint without
// killing the daemon.
Item {
    id: root

    property SettingsStore settings

    readonly property bool enabled: settings ? settings.nightLightEnabled : false
    readonly property int temperature: settings ? settings.nightLightTemperature : 4500

    property bool applying: false
    property int retries: 0
    property string status: ""
    // Whether this session has actually put a tint on screen. Turning night
    // light off with nothing applied should not wake hyprsunset.
    property bool tinted: false

    function setEnabled(value) {
        if (!root.settings)
            return;
        root.settings.nightLightEnabled = value;
        root.settings.save();
        root.apply();
    }

    function setTemperature(value) {
        if (!root.settings)
            return;
        root.settings.nightLightTemperature = Math.max(1000, Math.min(6500, value));
        root.settings.save();
        if (root.enabled)
            root.apply();
    }

    function apply() {
        if (!root.enabled && !root.tinted)
            return;
        root.retries = 0;
        root.run();
    }

    function run() {
        if (!root.settings || root.applying)
            return;
        root.applying = true;
        nightCtl.command = root.enabled
                ? ["hyprctl", "hyprsunset", "temperature", String(root.temperature)]
                : ["hyprctl", "hyprsunset", "identity"];
        nightCtl.running = true;
    }

    Process {
        id: nightCtl
        stdout: StdioCollector { id: nightOut }
        onExited: function (exitCode) {
            root.applying = false;
            if (exitCode === 0) {
                root.status = "";
                root.tinted = root.enabled;
                return;
            }
            // No daemon yet: start it once, then repeat the same command.
            if (root.retries === 0 && root.enabled) {
                root.retries = 1;
                root.status = "Starting hyprsunset…";
                Quickshell.execDetached(["sh", "-c",
                    "pgrep -x hyprsunset >/dev/null || hyprsunset >/dev/null 2>&1 &"]);
                retryTimer.restart();
                return;
            }
            root.status = "hyprsunset is not available";
        }
    }

    Timer {
        id: retryTimer
        interval: 700
        onTriggered: root.run()
    }

    // Pick up edits made in settings, and apply the saved state on load.
    onEnabledChanged: root.apply()
    onTemperatureChanged: if (root.enabled) root.apply()

    Component.onCompleted: if (root.enabled) root.apply()
}
