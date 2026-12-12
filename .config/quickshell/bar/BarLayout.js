.pragma library

// Module catalog for the bar. Every entry is a plain object so the layout can
// live in settings.json and be edited from the settings window.
//
// A module instance looks like:
//   { "type": "media", "id": "m1699999999-34", "gap": 0 }
// "gap" is extra space after the module. "flex" modules expand to fill the
// leftover space in their zone; "space" modules are a fixed width.

var catalog = [
    { "type": "launcher",      "label": "Launcher",       "hint": "Opens the overview" },
    { "type": "workspaces",    "label": "Workspaces",     "hint": "Workspace pills" },
    { "type": "title",         "label": "Window title",   "hint": "Focused window or Desktop" },
    { "type": "media",         "label": "Media",          "hint": "Now playing label" },
    { "type": "cava",          "label": "CAVA",           "hint": "Audio spectrum" },
    { "type": "idle",          "label": "Idle inhibit",   "hint": "Keep the screen awake" },
    { "type": "clipboard",     "label": "Clipboard",      "hint": "Recent copies from cliphist" },
    { "type": "emoji",         "label": "Emoji",          "hint": "Search and copy an emoji" },
    { "type": "weather",       "label": "Weather",        "hint": "Current conditions and forecast" },
    { "type": "battery",       "label": "Battery",        "hint": "Charge and power profile" },
    { "type": "nightlight",    "label": "Night light",    "hint": "Warm the screen with hyprsunset" },
    { "type": "cpu",           "label": "CPU",            "hint": "Processor load" },
    { "type": "ram",           "label": "Memory",         "hint": "Used memory" },
    { "type": "storage",       "label": "Disk",           "hint": "Root filesystem usage" },
    { "type": "netstat",       "label": "Network rate",   "hint": "Download and upload speed" },
    { "type": "tray",          "label": "System tray",    "hint": "Status notifier icons" },
    { "type": "updates",       "label": "Updates",        "hint": "Pending package count" },
    { "type": "volume",        "label": "Volume",         "hint": "Output volume" },
    { "type": "network",       "label": "Wi-Fi",          "hint": "Network status" },
    { "type": "bluetooth",     "label": "Bluetooth",      "hint": "Bluetooth status" },
    { "type": "clock",         "label": "Clock",          "hint": "Time and calendar" },
    { "type": "notifications", "label": "Notifications",  "hint": "Inbox and unread dot" },
    { "type": "divider",       "label": "Divider",        "hint": "Thin vertical line" },
    { "type": "separator",     "label": "Separator",      "hint": "Soft vertical accent" },
    { "type": "space",         "label": "Space",          "hint": "Fixed gap" },
    { "type": "flex",          "label": "Flexible space", "hint": "Pushes modules apart" },
    { "type": "group",         "label": "Group",          "hint": "Modules in one container" }
];

// Modules that can live inside a group. Groups do not nest, and flexible
// space only makes sense at zone level.
function canGroup(type) {
    return type !== "group" && type !== "flex";
}

var zones = ["left", "center", "right"];

// Per-instance options. Each module can carry its own settings so the same
// type can appear twice with different behaviour (two cava modules, a 12-hour
// clock next to a 24-hour clock, and so on). Missing keys fall back to the
// shell-wide setting or to the default here.
var optionCatalog = {
    "cava": [
        { "key": "style", "label": "Visualiser", "type": "choice",
          "choices": [{ "value": "bars", "label": "Bars" },
                      { "value": "wave", "label": "Wave" }], "default": "bars" },
        { "key": "mirrored", "label": "Mirror", "type": "bool", "default": false },
        { "key": "reversed", "label": "Reverse", "type": "bool", "default": false },
        { "key": "centered", "label": "Centre vertically", "type": "bool", "default": true },
        { "key": "showWhenIdle", "label": "Show when idle", "type": "bool", "default": true },
        { "key": "bands", "label": "Bands", "type": "int", "min": 8, "max": 56, "step": 2, "default": 32 },
        { "key": "height", "label": "Height", "type": "int", "min": 10, "max": 34, "step": 2, "default": 26 }
    ],
    "clock": [
        { "key": "seconds", "label": "Show seconds", "type": "bool", "default": true },
        { "key": "clock24h", "label": "24-hour clock", "type": "bool", "default": false }
    ],
    "title": [
        { "key": "showIcon", "label": "Application icon", "type": "bool", "default": true },
        { "key": "maxWidth", "label": "Max width", "type": "int", "min": 80, "max": 420, "step": 10, "default": 230 }
    ],
    "media": [
        { "key": "labelWidth", "label": "Label width", "type": "int", "min": 80, "max": 320, "step": 10, "default": 150 }
    ],
    "cpu": [
        { "key": "showLabel", "label": "Show percent", "type": "bool", "default": true }
    ],
    "ram": [
        { "key": "showLabel", "label": "Show percent", "type": "bool", "default": true }
    ],
    "storage": [
        { "key": "showLabel", "label": "Show percent", "type": "bool", "default": true }
    ],
    "netstat": [
        { "key": "showLabel", "label": "Show speeds", "type": "bool", "default": true }
    ],
    "updates": [
        { "key": "interval", "label": "Check every", "type": "int", "min": 5, "max": 240, "step": 5, "default": 30 },
        { "key": "hideWhenZero", "label": "Hide when zero", "type": "bool", "default": true }
    ]
};

function optionSchema(type) {
    return optionCatalog[type] || [];
}

function hasOptions(type) {
    return optionSchema(type).length > 0;
}

function optionDefault(type, key) {
    var schema = optionSchema(type);
    for (var i = 0; i < schema.length; i++) {
        if (schema[i].key === key)
            return schema[i]["default"];
    }
    return undefined;
}

// Values stored on the module win; anything absent follows the default.
function optionValue(item, type, key) {
    if (item && item.options && item.options[key] !== undefined)
        return item.options[key];
    return optionDefault(type, key);
}

// True when the module has its own value instead of following the default.
function hasOption(item, key) {
    return !!(item && item.options && item.options[key] !== undefined);
}

function catalogEntry(type) {
    for (var i = 0; i < catalog.length; i++) {
        if (catalog[i].type === type)
            return catalog[i];
    }
    return { "type": type, "label": type, "hint": "" };
}

function label(type) {
    return catalogEntry(type).label;
}

function hint(type) {
    return catalogEntry(type).hint;
}

function make(type) {
    var item = {
        "type": type,
        "id": "m" + Date.now() + "-" + Math.floor(Math.random() * 100000),
        "gap": 0
    };
    if (optionSchema(type).length > 0)
        item.options = {};
    if (type === "divider" || type === "separator")
        item.height = type === "separator" ? 16 : 20;
    if (type === "space")
        item.width = 12;
    if (type === "group")
        item.children = [];
    return item;
}

function cleanOption(value, definition) {
    if (definition.type === "bool")
        return value === true;
    if (definition.type === "int") {
        var number = Math.round(Number(value));
        if (isNaN(number))
            number = definition["default"];
        return Math.max(definition.min, Math.min(definition.max, number));
    }
    if (definition.type === "choice") {
        for (var i = 0; i < definition.choices.length; i++) {
            if (definition.choices[i].value === value)
                return value;
        }
        return definition["default"];
    }
    return value;
}

function cleanOptions(type, raw) {
    var schema = optionSchema(type);
    if (schema.length === 0)
        return undefined;
    var source = raw && typeof raw === "object" ? raw : {};
    var out = {};
    for (var i = 0; i < schema.length; i++) {
        var definition = schema[i];
        if (source[definition.key] !== undefined)
            out[definition.key] = cleanOption(source[definition.key], definition);
    }
    return out;
}

function cleanItem(item) {
    if (!item || typeof item !== "object" || typeof item.type !== "string")
        return null;
    var out = {
        "type": item.type,
        "id": typeof item.id === "string" ? item.id : make(item.type).id,
        "gap": typeof item.gap === "number" ? item.gap : 0
    };
    if (item.type === "divider" || item.type === "separator")
        out.height = typeof item.height === "number"
                     ? item.height
                     : (item.type === "separator" ? 16 : 20);
    if (item.type === "space")
        out.width = typeof item.width === "number" ? item.width : 12;
    if (item.type === "custom")
        out.customId = typeof item.customId === "string" ? item.customId : "";
    if (item.type === "group") {
        var children = [];
        var rawChildren = Array.isArray(item.children) ? item.children : [];
        for (var c = 0; c < rawChildren.length; c++) {
            var child = cleanItem(rawChildren[c]);
            if (child !== null && child.type !== "group")
                children.push(child);
        }
        out.children = children;
    }
    var options = cleanOptions(item.type, item.options);
    if (options !== undefined)
        out.options = options;
    return out;
}

function cleanZone(list) {
    var out = [];
    if (!list || !list.length)
        return out;
    for (var i = 0; i < list.length; i++) {
        var item = cleanItem(list[i]);
        if (item !== null)
            out.push(item);
    }
    return out;
}

function cleanLayout(layout) {
    var source = layout && typeof layout === "object" ? layout : {};
    var out = {};
    for (var i = 0; i < zones.length; i++) {
        var zone = zones[i];
        out[zone] = cleanZone(source[zone]);
    }
    return out;
}

// A per-monitor override may keep `extends`: the name of another layout
// ("*" or "" for the default one) whose zones it inherits. Only the zones it
// defines are stored, so a monitor that changes one zone does not need a copy
// of the whole bar.
function cleanOverride(layout) {
    var source = layout && typeof layout === "object" ? layout : {};
    var out = {};
    if (source.extends === true)
        out.extends = "*";
    else if (typeof source.extends === "string" && source.extends !== "")
        out.extends = source.extends;
    for (var i = 0; i < zones.length; i++) {
        var zone = zones[i];
        if (source[zone] !== undefined)
            out[zone] = cleanZone(source[zone]);
    }
    return out;
}

// Parent zones, with the override's own zones on top.
function mergeLayout(parent, override) {
    var out = cleanLayout(parent);
    for (var i = 0; i < zones.length; i++) {
        var zone = zones[i];
        if (override[zone] !== undefined)
            out[zone] = cleanZone(override[zone]);
    }
    return out;
}

// Keep only the zones that differ from the inherited layout, so saving an
// inheriting override stays a diff instead of a full copy.
function reduceToParent(full, parent) {
    var out = {};
    for (var i = 0; i < zones.length; i++) {
        var zone = zones[i];
        if (JSON.stringify(full[zone]) !== JSON.stringify(parent[zone]))
            out[zone] = full[zone];
    }
    return out;
}

function defaultLayout() {
    var sep = function () { return make("separator"); };
    return {
        "left": [make("launcher"), sep(), make("workspaces"), sep(),
                 make("title"), sep()],
        "center": [make("media"), sep(), make("cava"), sep(),
                   make("idle")],
        "right": [make("tray"), sep(), make("volume"), make("network"),
                  make("bluetooth"), sep(), make("clock"), sep(),
                  make("notifications")]
    };
}

function clone(layout) {
    return JSON.parse(JSON.stringify(layout));
}


// A saved widget is a module type plus its options; inserting one makes a new
// instance so the same preset can be reused in several zones.
function cleanWidget(widget) {
    if (!widget || typeof widget !== "object" || typeof widget.type !== "string")
        return null;
    // Groups carry children, which a widget cannot reproduce; saving one is
    // not offered and a stale entry is dropped.
    if (widget.type === "group")
        return null;
    var out = {
        "id": typeof widget.id === "string" ? widget.id : make(widget.type).id,
        "label": typeof widget.label === "string" ? widget.label : label(widget.type),
        "type": widget.type,
        "gap": typeof widget.gap === "number" ? widget.gap : 0,
        "options": cleanOptions(widget.type, widget.options) || {}
    };
    if (widget.type === "custom")
        out.customId = typeof widget.customId === "string" ? widget.customId : "";
    return out;
}

function flexCount(list) {
    var total = 0;
    for (var i = 0; i < list.length; i++) {
        if (list[i].type === "flex")
            total++;
    }
    return total;
}
