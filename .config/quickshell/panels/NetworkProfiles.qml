import QtQuick
import Quickshell.Io
import "./NetworkUtils.js" as NetworkUtils

// Saved NetworkManager profiles and VPN control, kept out of NetworkPanel so
// the panel can stay focused on access points and connection details.
Item {
    id: root

    property bool active: false

    property var profiles: []
    property bool profilesLoaded: false
    property string busy: ""
    property string notice: ""
    property bool noticeIsError: false

    readonly property var vpnProfiles: {
        return root.profiles.filter(function (profile) {
            return NetworkUtils.isVpnProfile(profile);
        }).sort(NetworkUtils.sortProfiles);
    }

    readonly property var wifiProfiles: {
        return root.profiles.filter(function (profile) {
            return NetworkUtils.isWifiProfile(profile);
        }).sort(NetworkUtils.sortSavedProfiles);
    }

    onActiveChanged: if (root.active) root.refresh()

    Timer {
        id: noticeTimer
        interval: 7000
        onTriggered: root.notice = ""
    }

    Process {
        id: listProcess
        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE,AUTOCONNECT-PRIORITY",
                  "connection", "show"]

        stdout: StdioCollector {
            id: listOut
        }

        onExited: function (exitCode) {
            root.profilesLoaded = true;
            if (exitCode !== 0) {
                root.showNotice(NetworkUtils.explainNmcli(listOut.text), true);
                return;
            }
            root.profiles = NetworkUtils.parseProfiles(listOut.text);
        }
    }

    Process {
        id: action
        property string actionName: ""
        property string actionVerb: ""

        stderr: StdioCollector {
            id: actionErr
        }

        onExited: function (exitCode) {
            var name = action.actionName;
            var verb = action.actionVerb;
            action.actionName = "";
            action.actionVerb = "";
            root.busy = "";
            if (exitCode !== 0) {
                root.showNotice(NetworkUtils.explainNmcli(actionErr.text), true);
            } else if (verb === "up") {
                root.showNotice("Connected to " + name, false);
            } else if (verb === "down") {
                root.showNotice("Disconnected " + name, false);
            } else {
                root.showNotice("Saved-network priority updated", false);
            }
            root.refresh();
        }
    }

    function refresh() {
        if (!root.active || listProcess.running || root.busy !== "")
            return;
        listProcess.running = true;
    }

    function showNotice(message, isError) {
        root.notice = message;
        root.noticeIsError = isError;
        noticeTimer.restart();
    }

    function runAction(name, verb, command) {
        if (root.busy !== "")
            return;
        root.busy = name;
        root.notice = "";
        action.actionName = name;
        action.actionVerb = verb;
        action.command = command;
        action.running = true;
    }

    function toggleVpn(profile) {
        if (!profile || root.busy !== "")
            return;
        var verb = profile.active ? "down" : "up";
        root.runAction(profile.name, verb,
                       ["nmcli", "connection", verb, profile.name]);
    }

    function moveSavedProfile(name, delta) {
        if (root.busy !== "")
            return;
        var move = NetworkUtils.moveProfile(root.wifiProfiles, name, delta);
        if (!move)
            return;
        root.runAction(move.name, "priority",
            ["nmcli", "connection", "modify", move.name,
             "connection.autoconnect-priority", String(move.priority)]);
    }
}
