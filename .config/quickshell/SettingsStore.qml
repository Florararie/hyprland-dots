import QtQuick
import Quickshell
import Quickshell.Io
import "BarLayout.js" as BarLayout
import "ColorMath.js" as ColorMath

// Live shell settings, persisted next to shell.qml so the shell stays
// self-contained whether it runs from the repo or an installed config.
Item {
    id: root

    property bool loaded: false

    // The single source of truth for shipped defaults. Typed properties below
    // read from this table, and save/load/reset enumerate its keys, so a new
    // setting only has to be declared once.
    readonly property var defaultValues: ({
        "barHeight": 44,
        "marginTop": 14,
        "marginBottom": 14,
        "marginLeft": 14,
        "marginRight": 14,
        "barRadius": 13,
        "barPadding": 12,
        "moduleSpacing": 6,
        "barOpacity": 0.96,
        "panelOpacity": 0.985,
        "barAutoHide": false,
        "barHideOnFullscreen": true,
        "barFloating": false,
        "panelBackdrop": false,
        // Name of the theme file in themes/ (without .json). Empty means the
        // built-in Flory palette shipped in Theme.qml.
        "themeName": "",
        // Per-colour overrides layered on top of the selected theme.
        "theme": ({}),
        "matugenScheme": "scheme-tonal-spot",
        "cavaBars": 32,
        "cavaHeight": 26,
        "cavaStyle": "bars",
        "cavaMirrored": false,
        "cavaReversed": false,
        "cavaCentered": true,
        "cavaShowWhenIdle": true,
        "showClockSeconds": true,
        "clock24h": false,
        "layout": BarLayout.defaultLayout(),
        "monitorLayouts": ({}),
        "widgets": [],
        "customModules": [],
        "osdPosition": "top-right",
        "osdTimeout": 1800,
        "toastTimeout": 5200,
        "toastMaxVisible": 4,
        "toastPosition": "top-right",
        "toastImages": true,
        "notificationBlocklist": "",
        // Keep the inbox across shell restarts (~/.local/share/quickshell).
        "notificationHistory": true,
        "launcherWidth": 640,
        "launcherCalculator": true,
        "launcherUsageRanking": true,
        // Invalidate the idle inhibitor while any MPRIS player is playing.
        "idleInhibitOnPlayback": true,
        "workspaceScroll": true,
        "nightLightEnabled": false,
        "nightLightTemperature": 4500,
        "weatherProvider": "open-meteo",
        "weatherCity": "",
        "weatherApiKey": "",
        "weatherUnits": "fahrenheit",
        "weatherRefreshMinutes": 15,
        "terminal": "kitty",
        "updateIntervalMinutes": 30,
        "hideUpdatesWhenZero": true,
        "powerLockCommand": "loginctl lock-session",
        "powerLogoutCommand": "hyprshutdown",
        "powerSleepCommand": "systemctl suspend",
        "powerRebootCommand": "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'",
        "powerShutdownCommand": "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'"
    })

    // Hand-edited values are clamped on load so an out-of-range number (say
    // barHeight: 0) cannot leave the bar unusable. Keys not listed are free
    // form. Bounds are looser than the settings UI on purpose.
    readonly property var ranges: ({
        "barHeight": [24, 80],
        "marginTop": [0, 200],
        "marginBottom": [0, 200],
        "marginLeft": [0, 200],
        "marginRight": [0, 200],
        "barRadius": [0, 40],
        "barPadding": [0, 40],
        "moduleSpacing": [0, 40],
        "barOpacity": [0.3, 1],
        "panelOpacity": [0.3, 1],
        "cavaBars": [8, 96],
        "cavaHeight": [8, 120],
        "osdTimeout": [500, 10000],
        "toastTimeout": [1000, 30000],
        "toastMaxVisible": [1, 10],
        "launcherWidth": [400, 1600],
        "updateIntervalMinutes": [1, 1440],
        "nightLightTemperature": [1000, 6500],
        "weatherRefreshMinutes": [5, 180]
    })

    // Bar geometry / look
    property int barHeight: defaultValues.barHeight
    // Screen gap per direction, so the bar can sit off-centre.
    property int marginTop: defaultValues.marginTop
    property int marginBottom: defaultValues.marginBottom
    property int marginLeft: defaultValues.marginLeft
    property int marginRight: defaultValues.marginRight
    property int barRadius: defaultValues.barRadius
    property int barPadding: defaultValues.barPadding
    property int moduleSpacing: defaultValues.moduleSpacing
    property real barOpacity: defaultValues.barOpacity
    property real panelOpacity: defaultValues.panelOpacity
    property bool barAutoHide: defaultValues.barAutoHide
    property bool barHideOnFullscreen: defaultValues.barHideOnFullscreen
    property bool barFloating: defaultValues.barFloating
    // Dim the desktop behind the launcher, menus and settings. Off draws only
    // the card, so Hyprland's layer animation never sweeps a full-screen tint.
    property bool panelBackdrop: defaultValues.panelBackdrop

    // Theme selection and the per-colour overrides layered on top of it.
    // themeName is a file in themes/ without its extension; empty is the
    // built-in Flory palette. theme entries are "#rrggbb" strings.
    property string themeName: defaultValues.themeName
    property var theme: ({})

    // Themes discovered in themes/, one entry per valid file.
    property var themes: []
    property string themeStatus: ""

    // Matugen wallpaper-color generation.
    property string matugenScheme: defaultValues.matugenScheme
    property var wallpaperSources: []
    property bool matugenRunning: false
    property string matugenStatus: ""

    readonly property string themesDirectory: Quickshell.shellDir + "/themes"

    readonly property string activeThemeLabel: {
        for (var i = 0; i < root.themes.length; i++) {
            if (root.themes[i].id === root.themeName)
                return root.themes[i].name;
        }
        return root.themeName === "" ? "Flory (default)" : root.themeName;
    }

    // Design details
    property real cavaBars: defaultValues.cavaBars
    property int cavaHeight: defaultValues.cavaHeight
    property string cavaStyle: defaultValues.cavaStyle
    property bool cavaMirrored: defaultValues.cavaMirrored
    property bool cavaReversed: defaultValues.cavaReversed
    property bool cavaCentered: defaultValues.cavaCentered
    property bool cavaShowWhenIdle: defaultValues.cavaShowWhenIdle
    property bool showClockSeconds: defaultValues.showClockSeconds
    property bool clock24h: defaultValues.clock24h

    // Per-monitor bar layouts. `layout` is the fallback used by monitors
    // without an override, so a fresh install never assumes a monitor setup.
    property var layout: BarLayout.cleanLayout(defaultValues.layout)
    property var monitorLayouts: ({})
    property var widgets: []
    property var customModules: []

    // Behaviour
    property string osdPosition: defaultValues.osdPosition
    property int osdTimeout: defaultValues.osdTimeout
    property int toastTimeout: defaultValues.toastTimeout
    property int toastMaxVisible: defaultValues.toastMaxVisible
    property string toastPosition: defaultValues.toastPosition
    property bool toastImages: defaultValues.toastImages
    property string notificationBlocklist: defaultValues.notificationBlocklist
    property bool notificationHistory: defaultValues.notificationHistory
    property int launcherWidth: defaultValues.launcherWidth
    property bool launcherCalculator: defaultValues.launcherCalculator
    property bool launcherUsageRanking: defaultValues.launcherUsageRanking
    property bool idleInhibitOnPlayback: defaultValues.idleInhibitOnPlayback
    property bool workspaceScroll: defaultValues.workspaceScroll
    property string terminal: defaultValues.terminal

    // Night light
    property bool nightLightEnabled: defaultValues.nightLightEnabled
    property int nightLightTemperature: defaultValues.nightLightTemperature

    // Weather
    property string weatherProvider: defaultValues.weatherProvider
    property string weatherCity: defaultValues.weatherCity
    property string weatherApiKey: defaultValues.weatherApiKey
    property string weatherUnits: defaultValues.weatherUnits
    property int weatherRefreshMinutes: defaultValues.weatherRefreshMinutes

    // Updates
    property int updateIntervalMinutes: defaultValues.updateIntervalMinutes
    property bool hideUpdatesWhenZero: defaultValues.hideUpdatesWhenZero

    // Power menu commands
    property string powerLockCommand: defaultValues.powerLockCommand
    property string powerLogoutCommand: defaultValues.powerLogoutCommand
    property string powerSleepCommand: defaultValues.powerSleepCommand
    property string powerRebootCommand: defaultValues.powerRebootCommand
    property string powerShutdownCommand: defaultValues.powerShutdownCommand

    // Fresh copies for load/reset so mutating a layout never edits the table.
    function defaults() {
        var copy = {};
        for (var key in root.defaultValues)
            copy[key] = root.defaultValues[key];
        copy.theme = ({});
        copy.layout = BarLayout.cleanLayout(root.defaultValues.layout);
        copy.monitorLayouts = ({});
        copy.widgets = [];
        copy.customModules = [];
        return copy;
    }

    // The terminal setting can carry arguments ("kitty --class foo"), so it
    // is split into argv rather than passed as a single element. An empty
    // setting falls back to the shipped default instead of launching nothing.
    function terminalCommand() {
        var value = typeof root.terminal === "string" ? root.terminal.trim() : "";
        if (value === "")
            value = root.defaultValues.terminal;
        return value.split(/\s+/);
    }

    // Layout helpers -----------------------------------------------------
    function layoutFor(monitorName) {
        var override = monitorName && root.monitorLayouts
                ? root.monitorLayouts[monitorName] : null;
        if (override && override.left !== undefined)
            return BarLayout.cleanLayout(override);
        return BarLayout.cleanLayout(root.layout);
    }

    function hasOverride(monitorName) {
        return !!(monitorName && root.monitorLayouts
                  && root.monitorLayouts[monitorName]);
    }

    function setLayoutFor(monitorName, nextLayout) {
        var cleaned = BarLayout.cleanLayout(nextLayout);
        if (!monitorName || monitorName === "*") {
            root.layout = cleaned;
        } else {
            var all = {};
            for (var key in root.monitorLayouts)
                all[key] = root.monitorLayouts[key];
            all[monitorName] = cleaned;
            root.monitorLayouts = all;
        }
        root.save();
    }

    function clearOverride(monitorName) {
        var all = {};
        for (var key in root.monitorLayouts) {
            if (key !== monitorName)
                all[key] = root.monitorLayouts[key];
        }
        root.monitorLayouts = all;
        root.save();
    }

    function addModule(monitorName, zone, type) {
        var next = root.layoutFor(monitorName);
        next[zone].push(BarLayout.make(type));
        root.setLayoutFor(monitorName, next);
    }

    function addCustomInstance(monitorName, zone, customId) {
        var item = BarLayout.make("custom");
        item.customId = customId;
        var next = root.layoutFor(monitorName);
        next[zone].push(item);
        root.setLayoutFor(monitorName, next);
    }

    function moveModule(monitorName, zone, index, delta) {
        var next = root.layoutFor(monitorName);
        var list = next[zone];
        var target = index + delta;
        if (target < 0 || target >= list.length)
            return;
        var item = list.splice(index, 1)[0];
        list.splice(target, 0, item);
        root.setLayoutFor(monitorName, next);
    }

    function moveModuleTo(monitorName, zone, from, to) {
        var next = root.layoutFor(monitorName);
        var list = next[zone];
        if (from < 0 || from >= list.length)
            return;
        to = Math.max(0, Math.min(list.length - 1, to));
        if (to === from)
            return;
        var item = list.splice(from, 1)[0];
        list.splice(to, 0, item);
        root.setLayoutFor(monitorName, next);
    }

    function removeModule(monitorName, zone, index) {
        var next = root.layoutFor(monitorName);
        next[zone].splice(index, 1);
        root.setLayoutFor(monitorName, next);
    }

    function updateModule(monitorName, zone, index, patch) {
        var next = root.layoutFor(monitorName);
        var item = next[zone][index];
        if (!item)
            return;
        for (var key in patch)
            item[key] = patch[key];
        root.setLayoutFor(monitorName, next);
    }

    function updateModuleOption(monitorName, zone, index, key, value) {
        var next = root.layoutFor(monitorName);
        var item = next[zone][index];
        if (!item)
            return;
        var options = {};
        for (var existing in item.options) {
            if (existing !== key)
                options[existing] = item.options[existing];
        }
        options[key] = value;
        item.options = options;
        root.setLayoutFor(monitorName, next);
    }

    function resetModuleOptions(monitorName, zone, index) {
        var next = root.layoutFor(monitorName);
        var item = next[zone][index];
        if (!item)
            return;
        item.options = {};
        root.setLayoutFor(monitorName, next);
    }

    // Reusable widgets ---------------------------------------------------
    function saveWidget(monitorName, zone, index) {
        var item = root.layoutFor(monitorName)[zone][index];
        if (!item)
            return;
        var widgetLabel = BarLayout.label(item.type);
        if (item.type === "custom") {
            for (var i = 0; i < root.customModules.length; i++) {
                if (root.customModules[i].id === item.customId)
                    widgetLabel = root.customModules[i].label;
            }
        }
        var widget = BarLayout.cleanWidget({
            "label": widgetLabel,
            "type": item.type,
            "gap": item.gap,
            "customId": item.customId || "",
            "options": item.options || {}
        });
        if (!widget)
            return;
        var next = root.widgets.slice();
        next.push(widget);
        root.widgets = next;
        root.save();
    }

    function removeWidget(id) {
        root.widgets = root.widgets.filter(function (widget) {
            return widget.id !== id;
        });
        root.save();
    }

    function insertWidget(monitorName, zone, id) {
        for (var i = 0; i < root.widgets.length; i++) {
            if (root.widgets[i].id !== id)
                continue;
            var next = root.layoutFor(monitorName);
            var item = BarLayout.cleanItem({
                "type": root.widgets[i].type,
                "gap": root.widgets[i].gap,
                "customId": root.widgets[i].customId || "",
                "options": root.widgets[i].options
            });
            if (!item)
                return;
            next[zone].push(item);
            root.setLayoutFor(monitorName, next);
            return;
        }
    }

    // Custom script modules ----------------------------------------------
    function cleanCustomModule(raw) {
        if (!raw || typeof raw !== "object")
            return null;
        var id = typeof raw.id === "string" && raw.id !== ""
                ? raw.id : "custom-" + Date.now();
        var mode = raw.mode === "watch" ? "watch" : "poll";
        var interval = Math.round(Number(raw.interval));
        if (isNaN(interval))
            interval = 5000;
        return {
            "id": id,
            "label": typeof raw.label === "string" && raw.label !== ""
                     ? raw.label : "Custom",
            "command": typeof raw.command === "string" ? raw.command : "",
            "mode": mode,
            "interval": Math.max(500, Math.min(600000, interval)),
            "format": typeof raw.format === "string" ? raw.format : "{{ output }}",
            "icon": typeof raw.icon === "string" ? raw.icon : "",
            "hideIfEmpty": raw.hideIfEmpty === true,
            "leftClick": typeof raw.leftClick === "string" ? raw.leftClick : "",
            "rightClick": typeof raw.rightClick === "string" ? raw.rightClick : "",
            "scrollUp": typeof raw.scrollUp === "string" ? raw.scrollUp : "",
            "scrollDown": typeof raw.scrollDown === "string" ? raw.scrollDown : ""
        };
    }

    function addCustomModule() {
        var next = root.customModules.slice();
        next.push(root.cleanCustomModule({
            "id": "custom-" + Date.now(),
            "label": "Custom module",
            "command": "echo hello",
            "mode": "poll",
            "interval": 5000,
            "format": "{{ output }}",
            "icon": "",
            "hideIfEmpty": false,
            "leftClick": "",
            "rightClick": "",
            "scrollUp": "",
            "scrollDown": ""
        }));
        root.customModules = next;
        root.save();
        return next[next.length - 1].id;
    }

    function updateCustomModule(id, patch) {
        var next = [];
        for (var i = 0; i < root.customModules.length; i++) {
            if (root.customModules[i].id !== id) {
                next.push(root.customModules[i]);
                continue;
            }
            var merged = {};
            for (var key in root.customModules[i])
                merged[key] = root.customModules[i][key];
            for (var changed in patch)
                merged[changed] = patch[changed];
            next.push(root.cleanCustomModule(merged));
        }
        root.customModules = next;
        root.save();
    }

    function removeCustomModule(id) {
        root.customModules = root.customModules.filter(function (module) {
            return module.id !== id;
        });
        root.save();
    }

    // Colours ------------------------------------------------------------
    function isHexColor(value) {
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value);
    }

    // The selected theme's colour, before this instance's manual overrides.
    function baseColor(name) {
        return Theme.baseColor(name);
    }

    function colorValue(name) {
        var override = root.theme ? root.theme[name] : undefined;
        return root.isHexColor(override) ? override : root.baseColor(name);
    }

    // Apply a colour without persisting it. Used directly while a picker is
    // being dragged, and by setColor for confirmed changes.
    // A value equal to the theme's own colour is not an override at all, so
    // editing a field and leaving it unchanged never leaves a Reset button
    // (or a stray settings.json entry) behind.
    function previewColor(name, value) {
        if (!root.isHexColor(value) || Theme.canonicalKey(name) === "")
            return false;
        var key = Theme.canonicalKey(name);
        var next = {};
        for (var existing in root.theme)
            next[existing] = root.theme[existing];
        if (value.toLowerCase() === String(root.baseColor(key)).toLowerCase())
            delete next[key];
        else
            next[key] = value;
        root.theme = next;
        Theme.applyOverrides(next);
        return true;
    }

    function setColor(name, value) {
        if (!root.previewColor(name, value))
            return;
        root.save();
    }

    // Drop an override without persisting it, for a cancelled preview.
    function previewClearColor(name) {
        var key = Theme.canonicalKey(name);
        var next = {};
        for (var existing in root.theme) {
            if (existing !== key)
                next[existing] = root.theme[existing];
        }
        root.theme = next;
        Theme.applyOverrides(next);
    }

    function clearColor(name) {
        root.previewClearColor(name);
        root.save();
    }

    // Back to the selected theme's own colours.
    function resetColors() {
        root.theme = ({});
        Theme.applyOverrides({});
        root.save();
    }

    function cleanTheme(raw) {
        return Theme.cleanPalette(raw);
    }

    // Theme files -------------------------------------------------------
    // A theme file is either our flat form
    //     { "name": "...", "colors": { "primary": "#rrggbb", ... } }
    // or a raw Matugen JSON dump ("colors" nodes with .dark/.default/.light),
    // so `matugen image x -j hex` output works without a custom template.
    function parseThemeObject(raw) {
        if (!raw || typeof raw !== "object")
            return null;
        var colors = raw.colors && typeof raw.colors === "object"
                ? raw.colors : raw;
        var flat = {};
        for (var key in colors) {
            var value = colors[key];
            if (typeof value === "string") {
                flat[key] = value;
                continue;
            }
            if (!value || typeof value !== "object")
                continue;
            var node = value.default || value.dark || value.light;
            if (node && typeof node === "object" && typeof node.color === "string")
                flat[key] = node.color;
            else if (typeof node === "string")
                flat[key] = node;
        }
        var palette = Theme.cleanPalette(flat);
        return Object.keys(palette).length > 0 ? palette : null;
    }

    function themeDisplayName(raw, fallback) {
        if (raw && typeof raw.name === "string" && raw.name.trim() !== "")
            return raw.name.trim();
        return fallback;
    }

    function themeSlug(name) {
        var slug = String(name).toLowerCase().trim()
                .replace(/[^a-z0-9]+/g, "-")
                .replace(/^-+|-+$/g, "");
        return slug === "" ? "theme" : slug;
    }

    function refreshThemes() {
        themeLister.running = true;
    }

    // themes.sh prints "@@THEME@@<path>" before each file. Anything that does
    // not parse or has no recognised colour key is left out of the picker.
    function consumeThemeList(text) {
        var next = [];
        var blocks = String(text).split("@@THEME@@");
        for (var i = 1; i < blocks.length; i++) {
            var block = blocks[i];
            var newline = block.indexOf("\n");
            if (newline < 0)
                continue;
            var path = block.substring(0, newline).trim();
            var id = path.split("/").pop().replace(/\.json$/, "");
            var raw = null;
            try {
                raw = JSON.parse(block.substring(newline + 1));
            } catch (error) {
                raw = null;
            }
            var palette = root.parseThemeObject(raw);
            if (!palette)
                continue;
            next.push({
                "id": id,
                "name": root.themeDisplayName(raw, id),
                "path": path,
                "palette": palette
            });
        }
        next.sort(function (a, b) { return a.name.localeCompare(b.name); });
        root.themes = next;
    }

    // Read the selected theme file and make it the base palette. An empty
    // themeName means the built-in Flory palette.
    function loadThemeFile() {
        if (root.themeName === "") {
            Theme.applyPalette({});
            Theme.applyOverrides(root.theme);
            return;
        }
        themeFile.path = "";
        themeFile.path = root.themesDirectory + "/" + root.themeName + ".json";
    }

    function selectTheme(id) {
        root.themeName = typeof id === "string" ? id : "";
        // A theme owns the whole palette, so old manual overrides would only
        // fight it. They are captured by "save as" first if wanted.
        root.theme = ({});
        root.themeStatus = "";
        root.loadThemeFile();
        root.save();
    }

    // Write what is on screen to themes/<slug>.json and select it. Saving
    // under an existing name replaces that theme.
    function saveThemeAs(name) {
        var label = typeof name === "string" ? name.trim() : "";
        if (label === "")
            return false;
        var id = root.themeSlug(label);
        var snapshot = Theme.paletteSnapshot();
        var payload = {
            "name": label,
            "variant": "dark",
            "colors": snapshot
        };
        themeWriter.path = root.themesDirectory + "/" + id + ".json";
        themeWriter.setText(JSON.stringify(payload, null, 2) + "\n");
        root.themeName = id;
        root.theme = ({});
        // The file holds the snapshot, so apply it directly instead of
        // racing the write against a re-read.
        Theme.applyPalette(snapshot);
        root.save();
        root.themeStatus = "Saved \"" + label + "\" to themes/" + id + ".json";
        root.refreshThemes();
        return true;
    }

    // Matugen -----------------------------------------------------------
    // Derived status colours: Material has no success/warning, so take the
    // primary accent's saturation/brightness and give them their own hue.
    function deriveAccent(hex, hue) {
        var hsv = ColorMath.hexToHsv(hex);
        return ColorMath.hsvToHex(hue,
                                  Math.max(0.32, Math.min(0.72, hsv[1])),
                                  Math.max(0.62, Math.min(0.92, hsv[2])));
    }

    function paletteFromMatugen(raw) {
        if (!raw || typeof raw !== "object" || !raw.colors)
            return null;
        var colors = raw.colors;

        function pick(name) {
            var node = colors[name];
            if (!node || typeof node !== "object")
                return "";
            var entry = node.default || node.dark || node.light;
            return entry && typeof entry.color === "string" ? entry.color : "";
        }

        var palette = {
            "background": pick("background"),
            // Matugen's surface equals its background; the low container
            // keeps the bar and its panels distinct.
            "surface": pick("surface_container_low"),
            "surfaceContainer": pick("surface_container"),
            "surfaceContainerHigh": pick("surface_container_high"),
            "onSurface": pick("on_surface"),
            "onSurfaceVariant": pick("on_surface_variant"),
            "outline": pick("outline"),
            "outlineVariant": pick("outline_variant"),
            "primary": pick("primary"),
            "secondary": pick("secondary"),
            "tertiary": pick("tertiary"),
            "error": pick("error")
        };
        if (palette.background === "" || palette.primary === "")
            return null;
        palette.success = root.deriveAccent(palette.primary, 142);
        palette.warning = root.deriveAccent(palette.primary, 40);
        return Theme.cleanPalette(palette);
    }

    function wallpaperLabel(source) {
        var file = source.path.split("/").pop();
        return source.monitor === "" ? file : source.monitor + " — " + file;
    }

    function refreshWallpapers() {
        wallpaperLister.running = true;
    }

    function consumeWallpapers(text) {
        var next = [];
        var lines = String(text).split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line === "")
                continue;
            var split = line.indexOf("|");
            var monitor = split < 0 ? "" : line.substring(0, split);
            var path = split < 0 ? line : line.substring(split + 1);
            if (path === "")
                continue;
            next.push({ "monitor": monitor, "path": path });
        }
        root.wallpaperSources = next;
    }

    function generateMatugen(wallpaper, scheme) {
        if (root.matugenRunning || wallpaper === "")
            return;
        root.matugenScheme = scheme && scheme !== "" ? scheme
                                                      : root.defaultValues.matugenScheme;
        root.matugenRunning = true;
        root.matugenStatus = "Generating colours…";
        matugenProcess.sourcePath = wallpaper;
        matugenProcess.command = [
            "matugen", "image", wallpaper,
            "-m", "dark",
            "-t", root.matugenScheme,
            "-j", "hex",
            "--dry-run",
            "--source-color-index", "0",
            "-q"
        ];
        matugenProcess.running = true;
    }

    function finishMatugen(output) {
        var raw = null;
        try {
            raw = JSON.parse(String(output));
        } catch (error) {
            raw = null;
        }
        var palette = root.paletteFromMatugen(raw);
        if (!palette) {
            root.matugenStatus = "Matugen produced no usable colours";
            return;
        }
        var file = matugenProcess.sourcePath.split("/").pop();
        var label = "Matugen · " + file;
        var payload = {
            "name": label,
            "variant": "dark",
            "matugen": {
                "source": matugenProcess.sourcePath,
                "scheme": root.matugenScheme
            },
            "colors": palette
        };
        themeWriter.path = root.themesDirectory + "/matugen.json";
        themeWriter.setText(JSON.stringify(payload, null, 2) + "\n");
        root.themeName = "matugen";
        root.theme = ({});
        Theme.applyPalette(palette);
        root.save();
        root.matugenStatus = "Applied " + label;
        root.refreshThemes();
    }

    // Persistence --------------------------------------------------------
    function apply(raw) {
        var data = null;
        try {
            data = JSON.parse(raw);
        } catch (error) {
            data = null;
        }

        if (!data || typeof data !== "object") {
            Theme.applyOverrides({});
            root.loaded = true;
            return;
        }

        var fallback = root.defaults();
        for (var key in fallback) {
            if (data[key] === undefined)
                continue;
            if (key === "layout")
                root.layout = BarLayout.cleanLayout(data[key]);
            else if (key === "monitorLayouts") {
                var overrides = {};
                if (data[key] && typeof data[key] === "object") {
                    for (var name in data[key])
                        overrides[name] = BarLayout.cleanLayout(data[key][name]);
                }
                root.monitorLayouts = overrides;
            } else if (key === "customModules") {
                var modules = [];
                if (Array.isArray(data[key])) {
                    for (var m = 0; m < data[key].length; m++) {
                        var custom = root.cleanCustomModule(data[key][m]);
                        if (custom)
                            modules.push(custom);
                    }
                }
                root.customModules = modules;
            } else if (key === "theme") {
                root.theme = root.cleanTheme(data[key]);
            } else if (key === "widgets") {
                var widgets = [];
                if (Array.isArray(data[key])) {
                    for (var w = 0; w < data[key].length; w++) {
                        var widget = BarLayout.cleanWidget(data[key][w]);
                        if (widget)
                            widgets.push(widget);
                    }
                }
                root.widgets = widgets;
            } else if (typeof data[key] === typeof fallback[key]) {
                root[key] = root.clampValue(key, data[key]);
            }
        }
        // Base palette first (async, from themes/), then manual overrides.
        root.loadThemeFile();
        root.loaded = true;
    }

    function clampValue(key, value) {
        var range = root.ranges[key];
        if (!range)
            return value;
        var number = Number(value);
        if (isNaN(number))
            return root.defaultValues[key];
        return Math.max(range[0], Math.min(range[1], number));
    }

    // Sliders and steppers change a property on every tick, so writes are
    // coalesced: save() schedules one disk write shortly after the last
    // change instead of rewriting settings.json on every event.
    function save() {
        if (!root.loaded)
            return;
        saveTimer.restart();
    }

    function flush() {
        saveTimer.stop();
        if (!root.loaded)
            return;
        var payload = {};
        var keys = root.defaults();
        for (var key in keys)
            payload[key] = root[key];
        file.setText(JSON.stringify(payload, null, 2));
    }

    function reset() {
        var fallback = root.defaults();
        for (var key in fallback)
            root[key] = fallback[key];
        root.loadThemeFile();
        root.save();
    }

    Timer {
        id: saveTimer
        interval: 300
        repeat: false
        onTriggered: root.flush()
    }

    // Do not lose a change made moments before the shell goes away.
    Component.onDestruction: root.flush()

    FileView {
        id: file
        path: Quickshell.shellDir + "/settings.json"
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: root.apply(text())
        onLoadFailed: root.loaded = true
    }

    // Theme files --------------------------------------------------------
    // Reads the selected theme. Missing or malformed files fall back to the
    // built-in palette and leave a message for the Colors page.
    FileView {
        id: themeFile
        path: ""
        blockLoading: true
        watchChanges: false
        printErrors: false

        onLoaded: {
            var raw = null;
            try {
                raw = JSON.parse(text());
            } catch (error) {
                raw = null;
            }
            var palette = root.parseThemeObject(raw);
            if (!palette) {
                root.themeStatus = "Theme \"" + root.themeName
                                   + "\" has no usable colours; showing the default";
                Theme.applyPalette({});
            } else {
                Theme.applyPalette(palette);
            }
            Theme.applyOverrides(root.theme);
        }

        onLoadFailed: {
            if (root.themeName === "")
                return;
            root.themeStatus = "Theme \"" + root.themeName
                               + "\" could not be read; showing the default";
            Theme.applyPalette({});
            Theme.applyOverrides(root.theme);
        }
    }

    // Writes saved themes and Matugen results.
    FileView {
        id: themeWriter
        path: ""
        atomicWrites: true
        watchChanges: false
        printErrors: false
    }

    Process {
        id: themeLister
        command: ["bash", Quickshell.shellDir + "/scripts/themes.sh",
                  "list", root.themesDirectory]
        stdout: StdioCollector {
            onStreamFinished: root.consumeThemeList(text)
        }
    }

    Process {
        id: wallpaperLister
        command: ["bash", Quickshell.shellDir + "/scripts/wallpapers.sh", "active"]
        stdout: StdioCollector {
            onStreamFinished: root.consumeWallpapers(text)
        }
    }

    Process {
        id: matugenProcess
        property string sourcePath: ""
        stdout: StdioCollector {
            onStreamFinished: if (root.matugenRunning) root.finishMatugen(text)
        }
        onExited: function (exitCode) {
            if (root.matugenStatus === "Generating colours…")
                root.matugenStatus = "Matugen failed (exit " + exitCode + ")";
            root.matugenRunning = false;
        }
    }

    // themes/ is part of the repo, but keep saving working if it was removed.
    Process {
        id: ensureThemesDir
        running: true
        command: ["bash", "-c", "mkdir -p \"$1\"", "themes", root.themesDirectory]
    }

    Component.onCompleted: {
        root.refreshThemes();
        root.refreshWallpapers();
    }
}
