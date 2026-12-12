import QtQuick
import Quickshell
import Quickshell.Io

// Values that must not live in settings.json: API keys and tokens. Stored in
// the shell data directory with owner-only permissions, so a copied or shared
// settings.json never leaks a key.
//
// Catalog entries marked `secret: true` are routed here by the settings rows;
// SettingsStore still validates the key but leaves it out of settings.json.
Item {
    id: root

    readonly property string path: Quickshell.dataDir + "/secrets.json"

    property bool loaded: false
    property var values: ({})

    readonly property string weatherApiKey: String(root.values.weatherApiKey || "").trim()

    function value(key) {
        return root.values[key] !== undefined ? root.values[key] : "";
    }

    function setValue(key, value) {
        var next = {};
        for (var k in root.values)
            next[k] = root.values[k];
        next[key] = value;
        root.values = next;
    }

    function apply(raw) {
        var data = null;
        try {
            data = JSON.parse(raw);
        } catch (error) {
            data = null;
        }
        var next = {};
        if (data !== null && typeof data === "object" && !Array.isArray(data)) {
            for (var key in data) {
                if (typeof data[key] === "string")
                    next[key] = data[key];
            }
        }
        root.values = next;
        root.loaded = true;
    }

    function save() {
        if (!root.loaded)
            return;
        saveTimer.restart();
    }

    function flush() {
        saveTimer.stop();
        if (!root.loaded)
            return;
        file.setText(JSON.stringify(root.values, null, 2));
        chmod.running = true;
    }

    Timer {
        id: saveTimer
        interval: 300
        repeat: false
        onTriggered: root.flush()
    }

    Component.onDestruction: root.flush()

    // The file is created with umask 077 and then chmod-ed on every write, so
    // it is owner-only from the first byte even if it did not exist yet.
    Process {
        id: prepare
        command: ["sh", "-c",
            "umask 077; mkdir -p \"$1\"; [ -e \"$2\" ] || : > \"$2\"; chmod 600 \"$2\"",
            "sh", Quickshell.dataDir, root.path]
        running: true
    }

    Process {
        id: chmod
        command: ["chmod", "600", root.path]
    }

    FileView {
        id: file
        path: root.path
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: root.apply(text())
        onLoadFailed: root.loaded = true
    }
}
