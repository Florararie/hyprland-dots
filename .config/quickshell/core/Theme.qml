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

    // Light counterpart of the built-in Flory palette, used when the palette
    // mode is Light and no theme file is selected.
    readonly property var lightPalette: ({
        "background": "#f3eff7",
        "surface": "#fbf8fd",
        "surfaceContainer": "#ece6f1",
        "surfaceContainerHigh": "#e3dcea",
        "outline": "#b9b0c4",
        "onSurface": "#1c1b1f",
        "onSurfaceVariant": "#5d5866",
        "outlineVariant": "#7d7787",
        "primary": "#8a4f70",
        "secondary": "#5f5590",
        "tertiary": "#2f6b7d",
        "error": "#b3261e",
        "success": "#2f7a45",
        "warning": "#8a6526"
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

    // True when the active base palette is a light one. Components use this
    // for the few places a gradient or hover state cannot be expressed with a
    // single palette colour.
    readonly property bool isLight: root.background.hslLightness > 0.55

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

    // Accessibility, mirrored from settings.json by SettingsStore. Text
    // helpers below scale every font size from these values, and animations
    // read reduceMotion so a change applies everywhere without a reload.
    property real fontScale: 1.0
    property bool reduceMotion: false
    property bool highContrast: false

    // Set by the bar: a solid bar hangs its popouts from itself instead of
    // floating them below with a gap. Panels read this to shape their plate.
    property bool panelsAttached: false
    // Surface opacity for popouts, mirrored from the panelOpacity setting.
    property real panelOpacity: 0.985
    // How far the popout plate flares out on each side where it meets the bar.
    // The concave shoulder radius, matching the panel's own corner radius so
    // the fillet rolls out evenly instead of stretching.
    readonly property int panelFlare: panelRadius
    // How far an attached panel tucks up behind the bar, so the join has no
    // hairline of wallpaper between the two surfaces.
    readonly property int panelOverlap: 2

    // Scale an authored font size for the current text-scale setting. All
    // text helpers and literal font sizes call this, so one setting grows the
    // bar, panels and settings window together.
    function fontSize(px) {
        return Math.max(1, Math.round(px * root.fontScale));
    }

    readonly property int fontXs: root.fontSize(9)
    readonly property int fontSm: root.fontSize(10)
    readonly property int fontMd: root.fontSize(11)

    // Settings window scale. Kept separate from the compact bar sizes so the
    // window stays readable without changing the bar's metrics.
    readonly property int uiTitle: root.fontSize(20)
    readonly property int uiHeading: root.fontSize(10)
    readonly property int uiBody: root.fontSize(12)
    readonly property int uiHint: root.fontSize(10)
    readonly property int uiRowHeight: 52

    // Reduced motion turns every shell transition into an instant change;
    // progress spinners keep their own durations because they carry state.
    readonly property int animFast: root.reduceMotion ? 0 : 130
    readonly property int animNormal: root.reduceMotion ? 0 : 190
    readonly property int animSlow: root.reduceMotion ? 0 : 280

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

    // Manual colour overrides layering basePalette, kept separately so a
    // repaint (theme load, high-contrast toggle) never stacks them twice.
    property var colorOverrides: ({})

    // Paint the base palette, then overrides, then the contrast adjustment
    // for high-contrast mode. Everything that changes a colour ends here.
    function paint() {
        var key;
        for (key in root.basePalette) {
            if (key in root.defaultPalette)
                root[key] = root.basePalette[key];
        }
        for (key in root.colorOverrides) {
            if (key in root.defaultPalette)
                root[key] = root.colorOverrides[key];
        }
        if (root.highContrast)
            root.boostContrast();
    }

    // Push muted text and borders toward the foreground. Mixing toward
    // onSurface works in both directions because it is dark on light palettes
    // and light on dark ones.
    function boostContrast() {
        root.onSurfaceVariant = root.mix(root.onSurfaceVariant, root.onSurface, 0.55);
        root.outline = root.mix(root.outline, root.onSurface, 0.65);
        root.outlineVariant = root.mix(root.outlineVariant, root.onSurface, 0.65);
    }

    onHighContrastChanged: root.paint()

    // Switch the base palette. Passing nothing (or an empty map) restores the
    // built-in Flory colours. Manual overrides are cleared with it; callers
    // that want them reapply applyOverrides afterwards.
    function applyPalette(palette) {
        var merged = {};
        for (var key in root.defaultPalette)
            merged[key] = root.defaultPalette[key];
        var cleaned = root.cleanPalette(palette);
        for (var name in cleaned)
            merged[name] = cleaned[name];

        root.basePalette = merged;
        root.colorOverrides = ({});
        root.paint();
    }

    // Apply a { key: "#hex" } override map on top of the base palette.
    function applyOverrides(overrides) {
        root.colorOverrides = root.cleanPalette(overrides);
        root.paint();
    }

    // The palette currently on screen, overrides included, as #rrggbb strings.
    // High contrast is a display aid, not a palette edit, so it is excluded:
    // saving a theme keeps the authored colours.
    function paletteSnapshot() {
        var snapshot = {};
        for (var i = 0; i < root.colorKeys.length; i++) {
            var key = root.colorKeys[i];
            var value = root.colorOverrides[key];
            if (!root.isHex(value))
                value = root.basePalette[key];
            if (!root.isHex(value))
                value = root.defaultPalette[key];
            snapshot[key] = root.colorToHex(value);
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

    // Low-alpha onSurface fills for hover states and raised plates. A 3-7%
    // tint reads clearly on a dark plate but nearly disappears on a light
    // one, so light palettes get a stronger mix for the same visual step.
    function overlay(strength) {
        var value = root.isLight
                    ? Math.min(0.30, strength + 0.055)
                    : strength;
        return root.alpha(root.onSurface, value);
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
