import QtQuick
import Quickshell
import Quickshell.Io

// Newline-delimited JSON event bus for external scripts.
//
// Every event is one JSON object per line on a Unix socket:
//   {"event":"media.changed","time":1760000000000,"playing":true,...}
// Connect with `socat - UNIX-CONNECT:$(qs ipc call shell eventSocket)` or
// `nc -U <path>`. New subscribers get a bus.ready line first. The IPC
// `events` command returns recent events for scripts that only want to poll.
//
// A shell reload destroys and recreates this item. Two instances briefly
// coexist, and a shared socket path makes the new server unlink the file the
// old one is still listening on. Each instance therefore binds a unique path;
// the documented stable path is a symlink to the current instance, refreshed
// on every start.
Item {
    id: bus

    // Connected sockets. Kept as a plain list so writes stay synchronous and
    // a slow subscriber only loses its own buffered data, not the shell.
    property var clients: []
    property var recent: []
    property int recentLimit: 100

    readonly property string runtimeDirectory: {
        var runtime = Quickshell.env("XDG_RUNTIME_DIR");
        if (runtime && runtime !== "")
            return runtime;
        var home = Quickshell.env("HOME");
        return (home && home !== "" ? home : "/tmp") + "/.local/share";
    }

    // Unique per shell instance, so a reload never collides with the previous
    // listener while both exist for a moment.
    readonly property string token: Date.now().toString(36) + "-"
                                    + Math.floor(Math.random() * 1679616)
                                          .toString(36)
    readonly property string socketPath: runtimeDirectory
                                         + "/quickshell-events-" + token + ".sock"
    // Public, stable path maintained as a symlink to socketPath.
    readonly property string publicSocketPath: runtimeDirectory
                                               + "/quickshell-events.sock"

    function attach(socket) {
        if (!socket || bus.clients.indexOf(socket) !== -1)
            return;
        var next = bus.clients.slice();
        next.push(socket);
        bus.clients = next;
        socket.write(JSON.stringify({
            "event": "bus.ready",
            "time": Date.now(),
            "socket": bus.publicSocketPath
        }) + "\n");
        bus.flushRecent(socket);
    }

    function detach(socket) {
        bus.clients = bus.clients.filter(function (client) {
            return client !== socket;
        });
    }

    // Send the recent backlog to a new subscriber so it can render current
    // state without waiting for the next change.
    function flushRecent(socket) {
        for (var i = 0; i < bus.recent.length; i++)
            socket.write(bus.recent[i] + "\n");
    }

    function emit(name, data) {
        var payload = { "event": name, "time": Date.now() };
        if (data && typeof data === "object") {
            for (var key in data)
                payload[key] = data[key];
        }
        var line = JSON.stringify(payload);

        var next = [];
        for (var i = 0; i < bus.clients.length; i++) {
            var client = bus.clients[i];
            if (client.connected) {
                client.write(line + "\n");
                next.push(client);
            }
        }
        bus.clients = next;

        var backlog = bus.recent.slice();
        backlog.push(line);
        while (backlog.length > bus.recentLimit)
            backlog.shift();
        bus.recent = backlog;
    }

    // `recent` holds serialized objects, one per event. Wrapping them this way
    // returns an array of objects rather than an array of JSON strings, which
    // is what `qs ipc call shell events` documents.
    function recentJson() {
        return "[" + bus.recent.join(",") + "]";
    }

    Component.onCompleted: bus.emit("shell.ready", {})

    // Point the stable path at this instance after the server binds. -n keeps
    // an existing symlink from being dereferenced, -f replaces it atomically.
    Process {
        command: ["ln", "-sfn", bus.socketPath, bus.publicSocketPath]
        Component.onCompleted: running = true
    }

    SocketServer {
        active: true
        path: bus.socketPath

        handler: Component {
            Socket {
                id: client

                onConnectedChanged: {
                    if (client.connected)
                        bus.attach(client);
                    else
                        bus.detach(client);
                }
            }
        }
    }
}
