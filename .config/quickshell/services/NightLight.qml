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
    // State last confirmed by a successful command, and the one currently in
    // flight. Requests made while `applying` are not dropped: the exit handler
    // reconciles against the newest desired state.
    property string appliedTarget: "identity"
    property string runningTarget: "identity"

    function setEnabled(value) {
        if (!root.settings)
            return;
        root.settings.nightLightEnabled = value;
        root.settings.save();
        root.apply();
    }

    function target() {
        return root.enabled ? "temperature:" + root.temperature : "identity";
    }

    function apply() {
        if (!root.settings)
            return;
        root.retries = 0;
        root.reconcile();
    }

    // Bring the screen to the current setting. Called on every change and after
    // each command exits, so only the newest state survives a burst of edits.
    function reconcile() {
        if (!root.settings || root.applying)
            return;
        const wanted = root.target();
        if (wanted === root.appliedTarget)
            return;
        // Turning off with nothing applied must not wake the daemon.
        if (!root.enabled && !root.tinted) {
            root.appliedTarget = "identity";
            return;
        }
        root.run(wanted);
    }

    function run(wanted) {
        root.applying = true;
        root.runningTarget = wanted;
        nightCtl.command = wanted === "identity"
                ? ["hyprctl", "hyprsunset", "identity"]
                : ["hyprctl", "hyprsunset", "temperature",
                   wanted.substring("temperature:".length)];
        nightCtl.running = true;
    }

    Process {
        id: nightCtl
        stdout: StdioCollector { id: nightOut }
        onExited: function (exitCode) {
            root.applying = false;
            if (exitCode === 0) {
                root.status = "";
                root.appliedTarget = root.runningTarget;
                root.tinted = root.runningTarget !== "identity";
                root.retries = 0;
                root.reconcile();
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
            // A newer request may have arrived while this one failed.
            if (root.target() !== root.runningTarget) {
                root.retries = 0;
                root.reconcile();
            }
        }
    }

    Timer {
        id: retryTimer
        interval: 700
        onTriggered: {
            if (root.target() === root.runningTarget) {
                root.run(root.runningTarget);
            } else {
                root.retries = 0;
                root.reconcile();
            }
        }
    }

    // Pick up edits made in settings, and apply the saved state on load.
    onEnabledChanged: root.apply()
    onTemperatureChanged: if (root.enabled) root.apply()

    Component.onCompleted: if (root.enabled) root.apply()
}
