import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../core"

Item {
    id: root

    required property var shellScreen
    property bool showIcon: true
    property int maxWidth: 240

    implicitWidth: Math.min(titleRow.implicitWidth, maxWidth)
    implicitHeight: 28

    readonly property var monitor: {
        var monitors = Hyprland.monitors.values;
        for (var i = 0; i < monitors.length; i++) {
            if (monitors[i].name === root.shellScreen.name)
                return monitors[i];
        }
        return null;
    }

    readonly property var toplevel: {
        var toplevels = Hyprland.toplevels.values;
        var active = Hyprland.activeToplevel;
        var wsId = monitor && monitor.activeWorkspace
                   ? monitor.activeWorkspace.id
                   : -1;
        if (wsId < 0)
            return null;

        // Only trust the focused toplevel when it is really on the workspace
        // this bar is showing, otherwise the last window's title sticks around
        // after switching to an empty workspace.
        if (active && active.workspace && active.workspace.id === wsId)
            return active;

        var onWorkspace = toplevels.filter(function (t) {
            return t.workspace !== null && t.workspace.id === wsId;
        });
        return onWorkspace.length > 0 ? onWorkspace[onWorkspace.length - 1] : null;
    }

    // HyprlandToplevel itself has no class field; the Wayland handle does.
    // Fall back to the last Hyprland IPC object for older data.
    readonly property string appId: {
        if (!toplevel)
            return "";
        if (toplevel.wayland && toplevel.wayland.appId)
            return toplevel.wayland.appId;
        var ipc = toplevel.lastIpcObject;
        return ipc && ipc.class ? String(ipc.class) : "";
    }

    // Wayle-style builtin mappings for windows whose class does not match a
    // desktop entry (Flatpaks, reverse-DNS ids, Electron wrappers).
    function mappedIcon(appId) {
        var id = appId.toLowerCase();
        var mappings = [
            ["*firefox*", "firefox"], ["*librewolf*", "librewolf"],
            ["*floorp*", "floorp"], ["*zen*", "zen-browser"],
            ["*chromium*", "chromium"], ["*google-chrome*", "google-chrome"],
            ["*microsoft-edge*", "microsoft-edge"], ["*brave*", "brave-browser"],
            ["*opera*", "opera"], ["*vivaldi*", "vivaldi"],
            ["*tor*", "tor-browser"], ["*waterfox*", "waterfox"],
            ["*discord*", "discord"], ["*vesktop*", "vesktop"],
            ["*legcord*", "legcord"], ["*webcord*", "webcord"],
            ["*equibop*", "equibop"], ["*element*", "element"],
            ["*signal*", "signal-desktop"], ["*slack*", "slack"],
            ["*telegram*", "telegram"], ["*thunderbird*", "thunderbird"],
            ["*alacritty*", "alacritty"], ["*ghostty*", "com.mitchellh.ghostty"],
            ["*kitty*", "kitty"], ["*konsole*", "konsole"],
            ["*wezterm*", "org.wezfurlong.wezterm"], ["*foot*", "foot"],
            ["*xterm*", "xterm"], ["*code*", "vscode"],
            ["*emacs*", "emacs"], ["*neovide*", "neovide"],
            ["*sublime*", "sublime-text"], ["*zed*", "zed"],
            ["*dolphin*", "dolphin"], ["*nautilus*", "org.gnome.Nautilus"],
            ["*nemo*", "nemo"], ["*pcmanfm*", "pcmanfm"],
            ["*thunar*", "Thunar"], ["*spotify*", "spotify"],
            ["*mpv*", "mpv"], ["*vlc*", "vlc"],
            ["*blender*", "blender"], ["*gimp*", "gimp"],
            ["*inkscape*", "inkscape"], ["*krita*", "krita"],
            ["*obsidian*", "obsidian"], ["*steam*", "steam"],
            ["*lutris*", "lutris"], ["*qbittorrent*", "qbittorrent"]
        ];

        for (var i = 0; i < mappings.length; i++) {
            var pattern = mappings[i][0];
            var regex = "^" + pattern.split("*").join(".*") + "$";
            if (new RegExp(regex).test(id))
                return mappings[i][1];
        }
        return "";
    }

    // Reading applications.length keeps this binding fresh while the async
    // desktop-entry scan finishes.
    readonly property var desktopEntry: {
        var scanned = DesktopEntries.applications.values.length;
        return root.appId !== "" ? DesktopEntries.heuristicLookup(root.appId) : null;
    }

    readonly property string iconSource: {
        var scanned = DesktopEntries.applications.values.length;
        if (root.appId === "")
            return "";

        if (desktopEntry && desktopEntry.icon) {
            var entryIcon = Quickshell.iconPath(desktopEntry.icon, true);
            if (entryIcon !== "")
                return entryIcon;
        }

        var id = root.appId.toLowerCase();
        var candidates = [id];
        var dot = id.lastIndexOf(".");
        if (dot >= 0 && dot < id.length - 1)
            candidates.push(id.substring(dot + 1));
        var mapped = root.mappedIcon(id);
        if (mapped !== "")
            candidates.push(mapped);

        for (var i = 0; i < candidates.length; i++) {
            if (Quickshell.hasThemeIcon(candidates[i]))
                return Quickshell.iconPath(candidates[i], true);
        }
        return "";
    }

    Row {
        id: titleRow
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Image {
            id: titleIcon
            anchors.verticalCenter: parent.verticalCenter
            width: 15
            height: 15
            visible: root.showIcon && source !== "" && status === Image.Ready
            source: root.iconSource
            sourceSize.width: 15
            sourceSize.height: 15
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        Text {
            id: fallbackIcon
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showIcon && root.toplevel !== null && !titleIcon.visible
            text: "\uf2d0"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
        }

        Text {
            id: titleText
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(20, Math.min(implicitWidth,
                                         root.maxWidth - (!root.showIcon
                                                          ? 0
                                                          : titleIcon.visible
                                                            ? titleIcon.width + titleRow.spacing
                                                            : fallbackIcon.visible
                                                              ? fallbackIcon.implicitWidth
                                                                + titleRow.spacing : 0)))
            text: root.toplevel && root.toplevel.title !== ""
                  ? root.toplevel.title
                  : "Desktop"
            color: Theme.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }
    }
}
