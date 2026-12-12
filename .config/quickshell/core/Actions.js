.pragma library

// One table for the actions the shell can run.
//
// The power menu renders its buttons from `powerActions`, and `shell.qml`
// resolves `quickshell ipc call shell action <name>` against both lists, so
// menus, IPC and keybinds always run the same command under the same name.
// Power commands still come from settings: `setting` names the catalog key
// and `command` is the shipped fallback.
//
// Power entry fields:
//   name        stable action name used by IPC and keybinds
//   label       button label
//   icon        Nerd Font glyph
//   accent      Theme color name, resolved by the renderer
//   setting     SettingsCatalog key holding the command
//   command     fallback command
//   confirm     ask before running when `powerConfirmActions` is on
//
// Custom actions come from `powerCustomActions`, one "Label = command" line
// each. They are appended after the fixed five and use the same name/command
// resolution, so keybinds can call them as `shell action custom-<slug>`.
//
// Media entry fields:
//   name        stable action name
//   label       spoken/listed label
//   method      MediaController function to call

var powerActions = [
    {
        "name": "lock", "label": "Lock", "icon": "\uf023",
        "accent": "secondary", "setting": "powerLockCommand",
        "command": "loginctl lock-session"
    },
    {
        "name": "logout", "label": "Logout", "icon": "\uf2f5",
        "accent": "primary", "setting": "powerLogoutCommand",
        "command": "hyprshutdown", "confirm": true
    },
    {
        "name": "sleep", "label": "Sleep", "icon": "\uf186",
        "accent": "tertiary", "setting": "powerSleepCommand",
        "command": "systemctl suspend"
    },
    {
        "name": "reboot", "label": "Reboot", "icon": "\uf021",
        "accent": "warning", "setting": "powerRebootCommand",
        "command": "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'",
        "confirm": true
    },
    {
        "name": "shutdown", "label": "Shutdown", "icon": "\uf011",
        "accent": "error", "setting": "powerShutdownCommand",
        "command": "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'",
        "confirm": true
    }
]

var mediaActions = [
    { "name": "playPause", "label": "Play / pause", "method": "toggle" },
    { "name": "next", "label": "Next track", "method": "next" },
    { "name": "previous", "label": "Previous track", "method": "previous" }
]

function find(list, name) {
    for (var i = 0; i < list.length; i++) {
        if (list[i].name === name)
            return list[i];
    }
    return null;
}

function slugify(text) {
    return String(text).toLowerCase().replace(/[^a-z0-9]+/g, "-")
               .replace(/^-+|-+$/g, "");
}

function customActions(text) {
    var rows = [];
    var seen = {};
    var lines = String(text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim();
        if (line === "" || line.charAt(0) === "#")
            continue;
        var split = line.indexOf("=");
        if (split < 1)
            continue;
        var label = line.substring(0, split).trim();
        var command = line.substring(split + 1).trim();
        var slug = slugify(label);
        if (label === "" || command === "" || slug === "")
            continue;
        var name = "custom-" + slug;
        if (seen[name])
            continue;
        seen[name] = true;
        rows.push({
            "name": name, "label": label, "icon": "\uf013",
            "accent": "secondary", "command": command,
            "custom": true, "confirm": false
        });
    }
    return rows;
}

function powerList(customText) {
    return powerActions.concat(customActions(customText));
}

function power(name, customText) {
    var fixed = find(powerActions, name);
    return fixed !== null ? fixed : find(customActions(customText), name);
}

// The command a menu or keybind should actually run, hooks included. Hook
// commands are joined with `;` so an after hook still runs after a failing
// action, and an empty hook adds nothing.
function commandFor(action, settings) {
    if (!action)
        return "";
    if (action.custom)
        return action.command;
    var value = settings ? settings[action.setting] : "";
    return value !== undefined && value !== null && value !== ""
           ? value : action.command;
}

function fullCommand(action, settings) {
    var parts = [];
    var before = settings ? String(settings.powerBeforeHook || "").trim() : "";
    var after = settings ? String(settings.powerAfterHook || "").trim() : "";
    if (before !== "")
        parts.push(before);
    parts.push(commandFor(action, settings));
    if (after !== "")
        parts.push(after);
    return parts.join("; ");
}

function media(name) {
    return find(mediaActions, name);
}

function all(customText) {
    var rows = [];
    var custom = customActions(customText);
    for (var i = 0; i < powerActions.length; i++)
        rows.push({ "name": powerActions[i].name, "label": powerActions[i].label,
                    "kind": "power" });
    for (var c = 0; c < custom.length; c++)
        rows.push({ "name": custom[c].name, "label": custom[c].label,
                    "kind": "custom" });
    for (var j = 0; j < mediaActions.length; j++)
        rows.push({ "name": mediaActions[j].name, "label": mediaActions[j].label,
                    "kind": "media" });
    return rows;
}
