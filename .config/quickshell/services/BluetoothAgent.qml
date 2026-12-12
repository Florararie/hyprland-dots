import QtQuick
import Quickshell
import Quickshell.Io

// Owns the Python BlueZ agent helper and the prompt currently waiting for the
// user. Quickshell exposes Bluetooth devices but no agent callbacks, so the
// helper is the only way to answer pairing confirmations and protected-service
// authorizations.
Item {
    id: root

    // { id, kind, name, address, code, uuid, service } or null.
    property var prompt: null
    property bool online: false
    property string status: "Starting pairing prompts…"

    readonly property string runtimeDirectory: {
        var runtime = Quickshell.env("XDG_RUNTIME_DIR");
        return runtime && runtime !== "" ? runtime : "/tmp";
    }
    readonly property string socketPath: runtimeDirectory
                                         + "/quickshell-btauth-"
                                         + Quickshell.env("USER") + ".sock"

    function consume(line) {
        var message = null;
        try {
            message = JSON.parse(line);
        } catch (error) {
            return;
        }
        if (!message || typeof message.event !== "string")
            return;

        if (message.event === "agent.ready") {
            root.online = true;
            root.status = "Ready";
        } else if (message.event === "agent.prompt") {
            root.prompt = message;
        } else if (message.event === "agent.done") {
            if (root.prompt && root.prompt.id === message.id)
                root.prompt = null;
        } else if (message.event === "agent.cancel") {
            root.prompt = null;
        } else if (message.event === "agent.error") {
            root.status = String(message.message || "Pairing agent error");
        }
    }

    function respond(id, accepted, value) {
        if (!agentSocket.connected)
            return false;
        var payload = {
            "id": id,
            "accept": accepted === true,
            "value": value === undefined ? "" : String(value)
        };
        agentSocket.write(JSON.stringify(payload) + "\n");
        if (root.prompt && root.prompt.id === id)
            root.prompt = null;
        return true;
    }

    // Display-only prompts have no D-Bus reply; the UI closes them locally.
    function dismissDisplay() {
        root.prompt = null;
    }

    Process {
        id: agentProcess
        running: true
        command: ["python3", Quickshell.shellDir + "/scripts/bluetooth-agent.py",
                  root.socketPath]

        stdout: SplitParser {
            onRead: function(line) { root.consume(line) }
        }

        stderr: StdioCollector {
            id: agentErr
        }

        onExited: function (exitCode) {
            // A second instance exits with 0 when the session helper already
            // owns the socket; leave that helper's prompt and state alone.
            if (exitCode === 0)
                return;
            root.online = false;
            root.prompt = null;
            var message = String(agentErr.text || "").trim();
            root.status = message !== ""
                          ? message.split("\n")[0]
                          : "Pairing prompts are unavailable";
        }
    }

    Socket {
        id: agentSocket
        path: root.socketPath
        connected: true

        parser: SplitParser {
            onRead: function(line) { root.consume(line) }
        }

        onError: function (error) {
            root.online = false;
            root.prompt = null;
            retryTimer.restart();
        }

        onConnectionStateChanged: {
            if (!agentSocket.connected) {
                root.online = false;
                root.prompt = null;
            }
        }
    }

    // The helper may still be binding its socket when the shell starts. Retry
    // quietly instead of spamming the log; a running helper exits immediately
    // (code 0) and this socket then connects to the existing instance.
    Timer {
        id: retryTimer
        interval: 700
        onTriggered: {
            agentSocket.connected = false;
            Qt.callLater(function () { agentSocket.connected = true; });
        }
    }
}
