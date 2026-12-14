.pragma library

// One record per display, keyed by monitor name in settings.json:
//   "desktopCavaDisplays": { "DP-2": { ...record... } }
// A monitor without a record has no desktop visualizer. The values below are
// the starting point when a display is first enabled.

var defaults = {
    "enabled": true,
    "bars": 128,
    "height": 128,
    "style": "bars",
    "mirrored": false,
    "reversed": false,
    "centered": false,
    "showWhenIdle": false,
    "fullWidth": true,
    "barWidth": 10,
    "margin": 32,
    "sideMargin": 32
};

function number(value, fallback, min, max) {
    var n = typeof value === "number" && isFinite(value)
            ? Math.round(value) : fallback;
    return Math.max(min, Math.min(max, n));
}

function boolean(value, fallback) {
    return typeof value === "boolean" ? value : fallback;
}

// Always returns a complete record, so callers never read a missing field.
function clean(raw) {
    var out = {};
    for (var key in defaults)
        out[key] = defaults[key];
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out;

    out.enabled = boolean(raw.enabled, defaults.enabled);
    out.bars = number(raw.bars, defaults.bars, 8, 128);
    out.height = number(raw.height, defaults.height, 8, 320);
    out.style = raw.style === "wave" ? "wave" : "bars";
    out.mirrored = boolean(raw.mirrored, defaults.mirrored);
    out.reversed = boolean(raw.reversed, defaults.reversed);
    out.centered = boolean(raw.centered, defaults.centered);
    out.showWhenIdle = boolean(raw.showWhenIdle, defaults.showWhenIdle);
    out.fullWidth = boolean(raw.fullWidth, defaults.fullWidth);
    out.barWidth = number(raw.barWidth, defaults.barWidth, 2, 80);
    out.margin = number(raw.margin, defaults.margin, 0, 500);
    out.sideMargin = number(raw.sideMargin, defaults.sideMargin, 0, 500);
    return out;
}

function cleanMap(raw) {
    var out = {};
    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out;
    for (var name in raw) {
        if (typeof name !== "string" || name === "")
            continue;
        out[name] = clean(raw[name]);
    }
    return out;
}
