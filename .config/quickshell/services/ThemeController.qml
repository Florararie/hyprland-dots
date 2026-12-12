import QtQuick
import Quickshell
import Quickshell.Io
import "../core/ColorMath.js" as ColorMath
import "../core"

// Theme engine for SettingsStore: colour overrides, theme files, paired
// dark/light palettes and Matugen generation. SettingsStore owns persistence
// and forwards its public theme API here.
Item {
    id: engine

    property SettingsStore store: null

    // Theme selection and the per-colour overrides layered on top of it.
    // themeName is a file in themes/ without its extension; empty is the
    // built-in Flory palette. theme entries are "#rrggbb" strings.
    property string themeName: store ? store.defaultValues.themeName : ""
    property var theme: ({})

    // Themes discovered in themes/, one entry per valid file.
    property var themes: []
    property string themeStatus: ""

    // Which half of a paired theme is on screen. Themes without a light
    // palette use the same colours for both modes.
    property string themeMode: store ? store.defaultValues.themeMode : "dark"
    readonly property string activeVariant: themeMode === "light" ? "light" : "dark"

    // Matugen wallpaper-color generation.
    property string matugenScheme: store ? store.defaultValues.matugenScheme : "content"
    property var matugenDarkPalette: null
    property string matugenPhase: ""
    property var wallpaperSources: []
    property bool matugenRunning: false
    property string matugenStatus: ""

    readonly property string themesDirectory: Quickshell.shellDir + "/themes"

    // Colours ------------------------------------------------------------
    function isHexColor(value) {
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value);
    }

    // The selected theme's colour, before this instance's manual overrides.
    function baseColor(name) {
        return Theme.baseColor(name);
    }

    function colorValue(name) {
        var override = store.theme ? store.theme[name] : undefined;
        return store.isHexColor(override) ? override : store.baseColor(name);
    }

    // Apply a colour without persisting it. Used directly while a picker is
    // being dragged, and by setColor for confirmed changes.
    // A value equal to the theme's own colour is not an override at all, so
    // editing a field and leaving it unchanged never leaves a Reset button
    // (or a stray settings.json entry) behind.
    function previewColor(name, value) {
        if (!store.isHexColor(value) || Theme.canonicalKey(name) === "")
            return false;
        var key = Theme.canonicalKey(name);
        var next = {};
        for (var existing in store.theme)
            next[existing] = store.theme[existing];
        if (value.toLowerCase() === String(store.baseColor(key)).toLowerCase())
            delete next[key];
        else
            next[key] = value;
        store.theme = next;
        Theme.applyOverrides(next);
        return true;
    }

    function setColor(name, value) {
        if (!store.previewColor(name, value))
            return;
        store.save();
    }

    // Drop an override without persisting it, for a cancelled preview.
    function previewClearColor(name) {
        var key = Theme.canonicalKey(name);
        var next = {};
        for (var existing in store.theme) {
            if (existing !== key)
                next[existing] = store.theme[existing];
        }
        store.theme = next;
        Theme.applyOverrides(next);
    }

    function clearColor(name) {
        store.previewClearColor(name);
        store.save();
    }

    // Back to the selected theme's own colours.
    function resetColors() {
        store.theme = ({});
        Theme.applyOverrides({});
        store.save();
    }

    function cleanTheme(raw) {
        return Theme.cleanPalette(raw);
    }

    // Theme files -------------------------------------------------------
    // A theme file is either our flat form
    //     { "name": "...", "colors": { "primary": "#rrggbb", ... } }
    // or a raw Matugen JSON dump ("colors" nodes with .dark/.default/.light),
    // so `matugen image x -j hex` output works without a custom template.
    function parseFlatPalette(raw) {
        if (!raw || typeof raw !== "object")
            return null;
        var palette = Theme.cleanPalette(raw);
        return Object.keys(palette).length > 0 ? palette : null;
    }

    // A theme document can pair palettes ({ "palettes": { dark, light } }),
    // use one flat palette, or be a raw Matugen dump whose colour nodes may
    // carry separate dark and light values. Everything becomes the same
    // { dark, light } shape; a single palette fills both modes.
    function parseThemeData(raw) {
        if (!raw || typeof raw !== "object")
            return null;
        var palettes = { dark: null, light: null };
        if (raw.palettes && typeof raw.palettes === "object") {
            palettes.dark = store.parseFlatPalette(raw.palettes.dark);
            palettes.light = store.parseFlatPalette(raw.palettes.light);
        }

        var colors = raw.colors && typeof raw.colors === "object"
                ? raw.colors : raw;
        var flatDark = {};
        var flatLight = {};

        function nodeColor(node) {
            if (node && typeof node === "object"
                    && typeof node.color === "string")
                return node.color;
            return typeof node === "string" ? node : "";
        }

        for (var key in colors) {
            var value = colors[key];
            if (typeof value === "string") {
                flatDark[key] = value;
                flatLight[key] = value;
                continue;
            }
            if (!value || typeof value !== "object")
                continue;
            var fallback = value.default;
            var darkValue = nodeColor(value.dark) || nodeColor(fallback);
            var lightValue = nodeColor(value.light) || nodeColor(fallback);
            if (darkValue !== "")
                flatDark[key] = darkValue;
            if (lightValue !== "")
                flatLight[key] = lightValue;
        }

        if (!palettes.dark)
            palettes.dark = store.parseFlatPalette(flatDark);
        if (!palettes.light)
            palettes.light = store.parseFlatPalette(flatLight);
        if (!palettes.dark && !palettes.light)
            return null;
        if (!palettes.dark)
            palettes.dark = palettes.light;
        if (!palettes.light)
            palettes.light = palettes.dark;

        return {
            "name": store.themeDisplayName(raw, ""),
            "variant": raw.variant === "light" ? "light" : "dark",
            "palettes": palettes,
            "hasPair": store.palettesDiffer(palettes.dark, palettes.light)
        };
    }

    // Kept for callers that only want the dark palette.
    function parseThemeObject(raw) {
        var data = store.parseThemeData(raw);
        return data ? data.palettes.dark : null;
    }

    function palettesDiffer(a, b) {
        if (!a || !b)
            return false;
        for (var i = 0; i < Theme.colorKeys.length; i++) {
            var key = Theme.colorKeys[i];
            if (a[key] !== b[key])
                return true;
        }
        return false;
    }

    function applyThemeData(data) {
        if (!data || !data.palettes)
            return;
        var palette = data.palettes[store.activeVariant] || data.palettes.dark;
        Theme.applyPalette(palette || {});
        Theme.applyOverrides(store.theme);
        if (store.themeMode === "light" && !data.hasPair && store.themeName !== "")
            store.themeStatus = "Theme \"" + store.themeName
                               + "\" has no light variant; both modes use the same colours";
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
            var data = store.parseThemeData(raw);
            if (!data)
                continue;
            next.push({
                "id": id,
                "name": data.name !== "" ? data.name : id,
                "path": path,
                "palette": data.palettes.dark,
                "palettes": data.palettes,
                "hasPair": data.hasPair
            });
        }
        next.sort(function (a, b) { return a.name.localeCompare(b.name); });
        store.themes = next;
    }

    // Read the selected theme file and make it the base palette. An empty
    // themeName means the built-in Flory palette.
    function loadThemeFile() {
        if (store.themeName === "") {
            // Flory ships a dark and a light palette; a theme file replaces
            // whichever mode is active.
            Theme.applyPalette(store.themeMode === "light"
                               ? Theme.lightPalette : {});
            Theme.applyOverrides(store.theme);
            return;
        }
        themeFile.path = "";
        themeFile.path = store.themesDirectory + "/" + store.themeName + ".json";
    }

    function selectTheme(id) {
        store.themeName = typeof id === "string" ? id : "";
        // A theme owns the whole palette, so old manual overrides would only
        // fight it. They are captured by "save as" first if wanted.
        store.theme = ({});
        store.themeStatus = "";
        store.loadThemeFile();
        store.save();
    }

    // Switching mode reloads the selected theme, so a paired file shows its
    // other palette. Manual overrides stay on top until the next save.
    function setThemeMode(mode) {
        var next = mode === "light" ? "light" : "dark";
        if (store.themeMode === next)
            return;
        store.themeMode = next;
        store.themeStatus = "";
        store.loadThemeFile();
        store.save();
    }

    function themeById(id) {
        for (var i = 0; i < store.themes.length; i++) {
            if (store.themes[i].id === id)
                return store.themes[i];
        }
        return null;
    }

    // Write what is on screen to themes/<slug>.json and select it. Saving
    // under an existing name replaces that theme's palette for the active
    // mode and keeps the other mode's palette, so dark and light can be
    // captured one after the other.
    function saveThemeAs(name) {
        var label = typeof name === "string" ? name.trim() : "";
        if (label === "")
            return false;
        var id = store.themeSlug(label);
        var snapshot = Theme.paletteSnapshot();
        var existing = store.themeById(id);
        var palettes = { "dark": null, "light": null };
        if (existing && existing.palettes) {
            palettes.dark = existing.palettes.dark;
            palettes.light = existing.palettes.light;
        }
        palettes[store.activeVariant] = snapshot;
        // Older readers only know `colors`, so mirror the active palette
        // there as well.
        var payload = {
            "name": label,
            "variant": store.activeVariant,
            "colors": snapshot,
            "palettes": {
                "dark": palettes.dark,
                "light": palettes.light
            }
        };
        themeWriter.path = store.themesDirectory + "/" + id + ".json";
        themeWriter.setText(JSON.stringify(payload, null, 2) + "\n");
        store.themeName = id;
        store.theme = ({});
        // The file holds the snapshot, so apply it directly instead of
        // racing the write against a re-read.
        Theme.applyPalette(snapshot);
        store.save();
        var pair = palettes.dark && palettes.light ? " (dark + light)" : "";
        store.themeStatus = "Saved \"" + label + "\" to themes/" + id + ".json" + pair;
        store.refreshThemes();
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
        palette.success = store.deriveAccent(palette.primary, 142);
        palette.warning = store.deriveAccent(palette.primary, 40);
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
        store.wallpaperSources = next;
    }

    // Matugen runs once per mode so a paired theme contains both palettes.
    function matugenArguments(wallpaper, mode) {
        return [
            "matugen", "image", wallpaper,
            "-m", mode,
            "-t", store.matugenScheme,
            "-j", "hex",
            "--dry-run",
            "--source-color-index", "0",
            "-q"
        ];
    }

    function generateMatugen(wallpaper, scheme) {
        if (store.matugenRunning || wallpaper === "")
            return;
        store.matugenScheme = scheme && scheme !== "" ? scheme
                                                      : store.store.defaultValues.matugenScheme;
        store.matugenRunning = true;
        store.matugenDarkPalette = null;
        store.matugenPhase = "dark";
        store.matugenStatus = "Generating dark colours…";
        matugenDarkProcess.sourcePath = wallpaper;
        matugenDarkProcess.command = store.matugenArguments(wallpaper, "dark");
        matugenDarkProcess.running = true;
    }

    function matugenFailed(exitCode) {
        store.matugenPhase = "";
        store.matugenRunning = false;
        store.matugenStatus = "Matugen failed (exit " + exitCode + ")";
    }

    function parseMatugenOutput(output) {
        var raw = null;
        try {
            raw = JSON.parse(String(output));
        } catch (error) {
            raw = null;
        }
        return store.paletteFromMatugen(raw);
    }

    function finishMatugenDark(output) {
        var palette = store.parseMatugenOutput(output);
        if (!palette) {
            store.matugenPhase = "";
            store.matugenRunning = false;
            store.matugenStatus = "Matugen produced no usable dark colours";
            return;
        }
        store.matugenDarkPalette = palette;
        store.matugenPhase = "light";
        store.matugenStatus = "Generating light colours…";
        matugenLightProcess.command = store.matugenArguments(
            matugenDarkProcess.sourcePath, "light");
        matugenLightProcess.running = true;
    }

    function finishMatugenLight(output) {
        var lightPalette = store.parseMatugenOutput(output);
        if (!lightPalette) {
            store.matugenPhase = "";
            store.matugenRunning = false;
            store.matugenStatus = "Matugen produced no usable light colours";
            return;
        }
        var darkPalette = store.matugenDarkPalette || lightPalette;
        var palettes = { "dark": darkPalette, "light": lightPalette };
        var active = palettes[store.activeVariant] || darkPalette;
        var file = matugenDarkProcess.sourcePath.split("/").pop();
        var label = "Matugen · " + file;
        var payload = {
            "name": label,
            "variant": store.activeVariant,
            "matugen": {
                "source": matugenDarkProcess.sourcePath,
                "scheme": store.matugenScheme
            },
            "colors": active,
            "palettes": palettes
        };
        themeWriter.path = store.themesDirectory + "/matugen.json";
        themeWriter.setText(JSON.stringify(payload, null, 2) + "\n");
        store.themeName = "matugen";
        store.theme = ({});
        Theme.applyPalette(active);
        store.save();
        store.matugenStatus = "Applied " + label + " (dark + light)";
        store.matugenPhase = "";
        store.matugenRunning = false;
        store.refreshThemes();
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
            var data = store.parseThemeData(raw);
            if (!data) {
                store.themeStatus = "Theme \"" + store.themeName
                                   + "\" has no usable colours; showing the default";
                Theme.applyPalette({});
                Theme.applyOverrides(store.theme);
            } else {
                store.applyThemeData(data);
            }
        }

        onLoadFailed: {
            if (store.themeName === "")
                return;
            store.themeStatus = "Theme \"" + store.themeName
                               + "\" could not be read; showing the default";
            Theme.applyPalette({});
            Theme.applyOverrides(store.theme);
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
                  "list", store.themesDirectory]
        stdout: StdioCollector {
            onStreamFinished: store.consumeThemeList(text)
        }
    }

    Process {
        id: wallpaperLister
        command: ["bash", Quickshell.shellDir + "/scripts/wallpapers.sh", "active"]
        stdout: StdioCollector {
            onStreamFinished: store.consumeWallpapers(text)
        }
    }

    Process {
        id: matugenDarkProcess
        property string sourcePath: ""
        property string collected: ""
        stdout: StdioCollector {
            onStreamFinished: matugenDarkProcess.collected = text
        }
        onExited: function (exitCode) {
            if (store.matugenPhase !== "dark")
                return;
            if (exitCode !== 0) {
                store.matugenFailed(exitCode);
                return;
            }
            store.finishMatugenDark(matugenDarkProcess.collected);
        }
    }

    Process {
        id: matugenLightProcess
        property string collected: ""
        stdout: StdioCollector {
            onStreamFinished: matugenLightProcess.collected = text
        }
        onExited: function (exitCode) {
            if (store.matugenPhase !== "light")
                return;
            if (exitCode !== 0) {
                store.matugenFailed(exitCode);
                return;
            }
            store.finishMatugenLight(matugenLightProcess.collected);
        }
    }

    // themes/ is part of the repo, but keep saving working if it was removed.
    Process {
        id: ensureThemesDir
        running: true
        command: ["bash", "-c", "mkdir -p \"$1\"", "themes", store.themesDirectory]
    }

    Component.onCompleted: {
        store.refreshThemes();
        store.refreshWallpapers();
    }
}
