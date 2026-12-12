import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history backed by cliphist.
//
// cliphist keeps the data; the shell only asks for a fresh list when the panel
// opens or after a copy/delete. Pins are shell-side copies in a small JSON file
// in the shell data directory, because cliphist has no pin concept and a wipe
// or retention trim would otherwise lose them.
Item {
    id: service

    property SettingsStore settings: null

    property var entries: []
    property var pinned: []
    property string pendingPinId: ""

    readonly property bool paused: settings ? settings.clipboardPaused : false
    readonly property string pinsPath: Quickshell.dataDir + "/clipboard-pins.json"

    FileView {
        id: pinsReader
        path: service.pinsPath
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: {
            var data = null;
            try {
                data = JSON.parse(text());
            } catch (error) {
                data = null;
            }
            service.pinned = Array.isArray(data) ? data : [];
        }
    }

    FileView {
        id: pinsWriter
        path: service.pinsPath
        atomicWrites: true
        watchChanges: false
        printErrors: false
    }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: service.entries = service.parse(text)
        }
    }

    Process {
        id: action
        onExited: service.refresh()
    }

    Process {
        id: copier
        onExited: {
            service.refresh();
            service.autoPaste();
        }
    }

    Process {
        id: decoder
        stdout: StdioCollector {
            onStreamFinished: service.addPin(text)
        }
    }

    Process {
        id: paster
    }

    Connections {
        target: service.settings
        function onClipboardPausedChanged() { service.syncWatcher(); }
        function onClipboardRetentionChanged() { service.syncWatcher(); }
    }

    Component.onCompleted: service.syncWatcher()

    function savePins() {
        pinsWriter.path = service.pinsPath;
        pinsWriter.setText(JSON.stringify(service.pinned));
    }

    function refresh() {
        lister.running = true;
    }

    function copy(id) {
        copier.command = ["sh", "-c",
            "cliphist decode \"$1\" | wl-copy", "sh", String(id)];
        copier.running = true;
    }

    function copyText(text) {
        Quickshell.clipboardText = String(text);
        service.autoPaste();
    }

    function pin(id) {
        service.pendingPinId = String(id);
        decoder.command = ["cliphist", "decode", String(id)];
        decoder.running = true;
    }

    function addPin(text) {
        var id = service.pendingPinId;
        if (id === "" || String(text) === "")
            return;
        for (var i = 0; i < service.pinned.length; i++) {
            if (String(service.pinned[i].id) === id)
                return;
        }
        var preview = String(text).replace(/\s+/g, " ").trim();
        if (preview.length > 160)
            preview = preview.substring(0, 159) + "…";
        var rows = service.pinned.slice();
        rows.unshift({
            "id": id,
            "text": String(text),
            "preview": preview === "" ? "(empty)" : preview,
            "pinnedAt": Date.now()
        });
        service.pinned = rows;
        service.savePins();
    }

    function unpin(id) {
        var rows = [];
        for (var i = 0; i < service.pinned.length; i++) {
            if (String(service.pinned[i].id) !== String(id))
                rows.push(service.pinned[i]);
        }
        service.pinned = rows;
        service.savePins();
    }

    function remove(id) {
        action.command = ["cliphist", "delete", String(id)];
        action.running = true;
    }

    function clearAll() {
        action.command = ["cliphist", "wipe"];
        action.running = true;
        service.entries = [];
    }

    function setPaused(paused) {
        if (!service.settings)
            return;
        service.settings.clipboardPaused = paused;
        service.settings.save();
    }

    // Optional auto-paste. wtype is not required for the panel to work; when
    // it is missing the copy still succeeds and only the keystroke is skipped.
    function autoPaste() {
        if (!service.settings || !service.settings.clipboardAutoPaste)
            return;
        paster.command = ["sh", "-c",
            "sleep 0.18; command -v wtype >/dev/null 2>&1 "
            + "&& wtype -M ctrl -k v -m ctrl"];
        paster.running = true;
    }

    // The shell is the only owner of the watcher pair, and the PIDs it started
    // live in a runtime file. A restart or pause therefore stops exactly this
    // shell's watchers, not a `wl-paste --watch` someone started by hand.
    function syncWatcher() {
        var retention = Math.max(10, Math.min(750,
            Math.round(Number(service.settings ? service.settings.clipboardRetention : 200) || 200)));
        // A pause can arrive while an unpause sync is still starting watchers,
        // so both invocations serialise on one lock file. Watchers close the
        // lock fd so they never keep it held after the script exits.
        var script = "lock=\"${XDG_RUNTIME_DIR:-/tmp}/quickshell-cliphist-watch.lock\"\n"
            + "exec 9>\"$lock\"\n"
            + "flock -w 5 9 || exit 0\n"
            + "pidfile=\"${XDG_RUNTIME_DIR:-/tmp}/quickshell-cliphist-watch.pid\"\n"
            + "if [ -f \"$pidfile\" ]; then\n"
            + "  while IFS= read -r pid; do\n"
            + "    [ -n \"$pid\" ] || continue\n"
            + "    cmd=$(tr '\\0' ' ' < \"/proc/$pid/cmdline\" 2>/dev/null) || continue\n"
            + "    case \"$cmd\" in *wl-paste*watch*cliphist*) kill \"$pid\" 2>/dev/null ;; esac\n"
            + "  done < \"$pidfile\"\n"
            + "  : > \"$pidfile\"\n"
            + "fi\n";
        if (service.settings && service.settings.clipboardPaused) {
            Quickshell.execDetached(["sh", "-c", script]);
            return;
        }
        script += "command -v cliphist >/dev/null 2>&1 || exit 0\n"
            + "command -v wl-paste >/dev/null 2>&1 || exit 0\n"
            + "sleep 0.1\n"
            + "wl-paste --type text --watch cliphist -max-items " + retention
            + " store >/dev/null 2>&1 9>&- &\necho $! >> \"$pidfile\"\n"
            + "wl-paste --type image --watch cliphist -max-items " + retention
            + " store >/dev/null 2>&1 9>&- &\necho $! >> \"$pidfile\"";
        Quickshell.execDetached(["sh", "-c", script]);
    }

    // cliphist list rows are "<id>\t<preview>". Image previews arrive as
    // "[[ binary data ... ]]"; keep them as image rows instead of raw text.
    function parse(text) {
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
}
