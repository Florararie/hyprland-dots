pragma Singleton
import QtQuick

// Shell palette. Keys follow Material 3 / Matugen naming (camelCase versions
// of Matugen's snake_case JSON keys), so a Matugen-generated colour set can be
// dropped into themes/ and used as-is. Everything reads these properties
// directly, so a palette change repaints the whole shell without a reload.
//
// The shipped Flory colours below are the built-in default theme. A palette
// from themes/*.json replaces them through applyPalette(); individual colour
// overrides from settings.json are layered on top by applyOverrides().
QtObject {
    id: root

    readonly property var defaultPalette: ({
        "background": "#0d0d1a",
        "surface": "#13131e",
        "surfaceContainer": "#1a1a2a",
        "surfaceContainerHigh": "#222232",
        "onSurface": "#e0d9f0",
        "onSurfaceVariant": "#8888aa",
        "outline": "#3d3d4d",
        "outlineVariant": "#565670",
        "primary": "#d699b6",
        "secondary": "#a79ad4",
        "tertiary": "#89b4c8",
        "error": "#e06b7a",
        "success": "#91c89a",
        "warning": "#c4a882"
    })

    // Keys a theme file may define, in palette order. Matugen names are the
    // snake_case form of these ("onSurface" <-> "on_surface").
    readonly property var colorKeys: [
        "background", "surface", "surfaceContainer", "surfaceContainerHigh",
        "outline", "onSurface", "onSurfaceVariant", "outlineVariant",
        "primary", "secondary", "tertiary", "error", "success", "warning"
    ]

    readonly property var colorLabels: ({
        "background": "Bar background",
        "surface": "Panel surface",
        "surfaceContainer": "Raised surface",
        "surfaceContainerHigh": "Hover surface",
        "outline": "Border",
        "onSurface": "Foreground",
        "onSurfaceVariant": "Muted text",
        "outlineVariant": "Dim text",
        "primary": "Primary accent",
        "secondary": "Secondary accent",
        "tertiary": "Tertiary accent",
        "error": "Error",
        "success": "Success",
        "warning": "Warning"
    })

    // Old Flory names, accepted in theme files and settings.json so palettes
    // written before the Material 3 migration keep working.
    readonly property var legacyKeys: ({
        "bg": "background",
        "surfaceAlt": "surfaceContainer",
        "hover": "surfaceContainerHigh",
        "border": "outline",
        "fg": "onSurface",
        "fgMuted": "onSurfaceVariant",
        "fgDim": "outlineVariant",
        "pink": "primary",
        "purple": "secondary",
        "blue": "tertiary",
        "green": "success",
        "yellow": "warning",
        "red": "error"
    })

    // The palette of the selected theme, before per-colour overrides.
    property var basePalette: root.defaultPalette

    property color background: root.defaultPalette.background
    property color surface: root.defaultPalette.surface
    property color surfaceContainer: root.defaultPalette.surfaceContainer
    property color surfaceContainerHigh: root.defaultPalette.surfaceContainerHigh
    property color outline: root.defaultPalette.outline
    property color onSurface: root.defaultPalette.onSurface
    property color onSurfaceVariant: root.defaultPalette.onSurfaceVariant
    property color outlineVariant: root.defaultPalette.outlineVariant
    property color primary: root.defaultPalette.primary
    property color secondary: root.defaultPalette.secondary
    property color tertiary: root.defaultPalette.tertiary
    property color error: root.defaultPalette.error
    property color success: root.defaultPalette.success
    property color warning: root.defaultPalette.warning

    readonly property string fontFamily: "JetBrainsMono Nerd Font"

    // The bar floats with the same gap on every edge of the screen.
    readonly property int barHeight: 44
    readonly property int barMargin: 14
    readonly property int barRadius: 13
    readonly property int barPadding: 12
    readonly property int clusterGap: 10
    readonly property int buttonRadius: 8
    readonly property int panelRadius: 16
    readonly property int panelPadding: 18
    readonly property int tileRadius: 11
    readonly property int knobRadius: 5

    readonly property int fontXs: 9
    readonly property int fontSm: 10
    readonly property int fontMd: 11
    readonly property int fontLg: 13
    readonly property int fontXl: 24

    readonly property int animFast: 130
    readonly property int animNormal: 190
    readonly property int animSlow: 280

    function isHex(value) {
        return typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value);
    }

    // Accepts both our camelCase keys and Matugen's snake_case ones.
    function canonicalKey(key) {
        if (typeof key !== "string" || key === "")
            return "";
        var camel = key.replace(/_([a-z])/g, function (match, letter) {
            return letter.toUpperCase();
        });
        if (camel in root.defaultPalette)
            return camel;
        if (key in root.legacyKeys)
            return root.legacyKeys[key];
        if (camel in root.legacyKeys)
            return root.legacyKeys[camel];
        return "";
    }

    // Merge a partial palette over the built-in default. Unknown keys and
    // malformed values are ignored so a bad theme file cannot break the UI.
    function cleanPalette(raw) {
        var cleaned = {};
        if (!raw || typeof raw !== "object")
            return cleaned;
        for (var key in raw) {
            var target = root.canonicalKey(key);
            if (target === "" || !root.isHex(raw[key]))
                continue;
            cleaned[target] = raw[key];
        }
        return cleaned;
    }

    function baseColor(name) {
        var key = root.canonicalKey(name);
        if (key === "")
            return "";
        var value = root.basePalette ? root.basePalette[key] : undefined;
        return root.isHex(value) ? value : root.defaultPalette[key];
    }

    // Switch the base palette. Passing nothing (or an empty map) restores the
    // built-in Flory colours.
    function applyPalette(palette) {
        var merged = {};
        for (var key in root.defaultPalette)
            merged[key] = root.defaultPalette[key];
        var cleaned = root.cleanPalette(palette);
        for (var name in cleaned)
            merged[name] = cleaned[name];

        root.basePalette = merged;
        for (var key2 in merged) {
            if (key2 in root.defaultPalette)
                root[key2] = merged[key2];
        }
    }

    // Apply a { key: "#hex" } override map on top of the base palette.
    function applyOverrides(overrides) {
        root.applyPalette(root.basePalette);
        var cleaned = root.cleanPalette(overrides);
        for (var key in cleaned) {
            if (key in root.defaultPalette)
                root[key] = cleaned[key];
        }
    }

    // The palette currently on screen, overrides included, as #rrggbb strings.
    // This is what "save current palette as a theme" writes to disk.
    function paletteSnapshot() {
        var snapshot = {};
        for (var i = 0; i < root.colorKeys.length; i++) {
            var key = root.colorKeys[i];
            snapshot[key] = root.colorToHex(root[key]);
        }
        return snapshot;
    }

    function resetColors() {
        root.applyOverrides({});
    }

    function clamp(value, low, high) {
        return Math.max(low, Math.min(high, value));
    }

    function components(c) {
        if (typeof c === "string") {
            var h = c.replace("#", "");
            return [parseInt(h.substring(0, 2), 16),
                    parseInt(h.substring(2, 4), 16),
                    parseInt(h.substring(4, 6), 16)];
        }
        return [c.r * 255, c.g * 255, c.b * 255];
    }

    function colorToHex(c) {
        var parts = root.components(c);
        var text = "#";
        for (var i = 0; i < 3; i++) {
            var channel = Math.round(root.clamp(parts[i], 0, 255)).toString(16);
            text += channel.length === 1 ? "0" + channel : channel;
        }
        return text;
    }

    function alpha(c, a) {
        var parts = root.components(c);
        return Qt.rgba(parts[0] / 255, parts[1] / 255, parts[2] / 255, a);
    }

    function mix(a, b, t) {
        var ac = root.components(a);
        var bc = root.components(b);
        var t2 = root.clamp(t, 0, 1);
        return Qt.rgba((ac[0] + (bc[0] - ac[0]) * t2) / 255,
                       (ac[1] + (bc[1] - ac[1]) * t2) / 255,
                       (ac[2] + (bc[2] - ac[2]) * t2) / 255, 1);
    }
}
