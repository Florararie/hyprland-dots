.pragma library

// Small HSV helpers for the settings colour picker. Colours stay plain
// #rrggbb strings in settings.json; HSV only exists while the picker is open.

function clamp01(value) {
    return Math.max(0, Math.min(1, value));
}

function parseHex(hex) {
    if (typeof hex !== "string")
        return [0, 0, 0];
    var h = hex.replace("#", "");
    if (h.length !== 6)
        return [0, 0, 0];
    return [parseInt(h.substring(0, 2), 16) / 255,
            parseInt(h.substring(2, 4), 16) / 255,
            parseInt(h.substring(4, 6), 16) / 255];
}

// Returns [hue 0-360, saturation 0-1, value 0-1].
function hexToHsv(hex) {
    var rgb = parseHex(hex);
    var r = rgb[0];
    var g = rgb[1];
    var b = rgb[2];
    var max = Math.max(r, Math.max(g, b));
    var min = Math.min(r, Math.min(g, b));
    var delta = max - min;
    var hue = 0;

    if (delta > 0) {
        if (max === r)
            hue = ((g - b) / delta) % 6;
        else if (max === g)
            hue = (b - r) / delta + 2;
        else
            hue = (r - g) / delta + 4;
        hue *= 60;
        if (hue < 0)
            hue += 360;
    }

    return [hue, max === 0 ? 0 : delta / max, max];
}

function channel(value) {
    var c = Math.round(clamp01(value) * 255);
    var text = c.toString(16);
    return text.length === 1 ? "0" + text : text;
}

// WCAG relative luminance and contrast ratio for #rrggbb colours. Values
// above 1 are possible with alpha, so they are clamped first.
function srgbChannel(value) {
    var v = clamp01(value);
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

function luminance(hex) {
    var rgb = parseHex(String(hex));
    return 0.2126 * srgbChannel(rgb[0])
         + 0.7152 * srgbChannel(rgb[1])
         + 0.0722 * srgbChannel(rgb[2]);
}

function contrastRatio(foreground, background) {
    var a = luminance(String(foreground));
    var b = luminance(String(background));
    var lighter = Math.max(a, b);
    var darker = Math.min(a, b);
    return (lighter + 0.05) / (darker + 0.05);
}

function hsvToHex(hue, saturation, value) {
    var h = ((hue % 360) + 360) % 360;
    var s = clamp01(saturation);
    var v = clamp01(value);
    var c = v * s;
    var x = c * (1 - Math.abs((h / 60) % 2 - 1));
    var m = v - c;
    var r = 0;
    var g = 0;
    var b = 0;

    if (h < 60) { r = c; g = x; }
    else if (h < 120) { r = x; g = c; }
    else if (h < 180) { g = c; b = x; }
    else if (h < 240) { g = x; b = c; }
    else if (h < 300) { r = x; b = c; }
    else { r = c; b = x; }

    return "#" + channel(r + m) + channel(g + m) + channel(b + m);
}
