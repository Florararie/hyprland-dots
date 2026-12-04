import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Hyprland's IPC "dispatch" entry point is version/config dependent. Recent
// Lua-config builds interpret the payload as Lua (`hl.dsp...`) and reject the
// classic `workspace 3` form, while classic builds reject Lua. Detect which
// one this session uses so switching works on both.
Item {
    id: root

    property bool luaStyle: false
    property bool detected: false

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
              + "/hypr/hyprland.lua"
        blockLoading: true
        printErrors: false
        onLoaded: {
            root.luaStyle = true;
            root.detected = true;
        }
        onLoadFailed: {
            root.luaStyle = false;
            root.detected = true;
        }
    }

    function workspace(id) {
        if (root.luaStyle)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })");
        else
            Hyprland.dispatch("workspace " + id);
    }

    function workspaceRelative(delta) {
        var step = delta > 0 ? "e+1" : "e-1";
        if (root.luaStyle)
            Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + step + "\" })");
        else
            Hyprland.dispatch("workspace " + step);
    }

    function focusMonitor(name) {
        if (root.luaStyle)
            Hyprland.dispatch("hl.dsp.focus({ monitor = \"" + name + "\" })");
        else
            Hyprland.dispatch("focusmonitor " + name);
    }
}
