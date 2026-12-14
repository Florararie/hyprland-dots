import QtQuick
import Quickshell
import Quickshell.Io
import "../bar/BarLayout.js" as BarLayout
import "../core/DesktopCavaConfig.js" as DesktopCavaConfig
import "../core/SettingsCatalog.js" as Catalog
import "../core"

// Live shell settings, persisted next to shell.qml so the shell stays
// self-contained whether it runs from the repo or an installed config.
Item {
    id: root

    property bool loaded: false

    // Problems found in settings.json (unknown keys, wrong types, clamped or
    // invalid values). Shown at the top of the settings window and logged, so
    // a hand edit never fails silently.
    property var diagnostics: []

    // Defaults and bounds live in SettingsCatalog.js, one table shared with
    // the generated settings rows and docs/SETTINGS.md. Typed properties
    // below read from this object and save/load/reset enumerate its keys.
    readonly property var defaultValues: {
        var base = Catalog.defaults();
        base.layout = BarLayout.defaultLayout();
        base.monitorLayouts = ({});
        base.desktopCavaDisplays = ({});
        base.theme = ({});
        base.widgets = [];
        base.layoutPresets = [];
        base.customModules = [];
        base.notificationAppRules = [];
        return base;
    }

    readonly property var ranges: Catalog.ranges()

    // Bar geometry / look
    property int barHeight: defaultValues.barHeight
    // Screen gap per direction, so the bar can sit off-centre.
    property int marginTop: defaultValues.marginTop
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

    // Accessibility. Theme reads these live, so text size, borders and
    // animation durations update without reloading the shell.
    property real fontScale: defaultValues.fontScale
    property bool reduceMotion: defaultValues.reduceMotion
    property bool highContrast: defaultValues.highContrast

    // Theme state lives in ThemeController; these aliases keep the store's
    // public API unchanged for settings pages and the shell.
    ThemeController {
        id: themeController
        store: root
    }

    property alias themeName: themeController.themeName
    property alias theme: themeController.theme
    property alias themes: themeController.themes
    property alias themeStatus: themeController.themeStatus
    property alias themeMode: themeController.themeMode
    readonly property string activeVariant: themeController.activeVariant
    property alias matugenScheme: themeController.matugenScheme
    property alias matugenDarkPalette: themeController.matugenDarkPalette
    property alias matugenPhase: themeController.matugenPhase
    property alias wallpaperSources: themeController.wallpaperSources
    property alias matugenRunning: themeController.matugenRunning
    property alias matugenStatus: themeController.matugenStatus
    readonly property string themesDirectory: themeController.themesDirectory

    // Design details
    property real cavaBars: defaultValues.cavaBars
    property int cavaHeight: defaultValues.cavaHeight
    property string cavaStyle: defaultValues.cavaStyle
    property bool cavaMirrored: defaultValues.cavaMirrored
    property bool cavaReversed: defaultValues.cavaReversed
    property bool cavaCentered: defaultValues.cavaCentered
    property bool cavaShowWhenIdle: defaultValues.cavaShowWhenIdle
    // Desktop visualizer, one record per display keyed by monitor name.
    property var desktopCavaDisplays: ({})
    property bool showClockSeconds: defaultValues.showClockSeconds
    property bool clock24h: defaultValues.clock24h
    property string calendarCountry: defaultValues.calendarCountry

    readonly property string detectedCalendarCountry: {
        var name = Qt.locale().name;
        var parts = name.split("_");
        if (parts.length > 1 && parts[1].length === 2)
            return parts[1].toUpperCase();
        return "US";
    }

    // Per-monitor bar layouts. `layout` is the fallback used by monitors
    // without an override, so a fresh install never assumes a monitor setup.
    property var layout: BarLayout.cleanLayout(defaultValues.layout)
    property var monitorLayouts: ({})
    property var widgets: []
    // Named full layouts the editor can save and apply to the default layout
    // or to one monitor.
    property var layoutPresets: []
    property var customModules: []

    // Behaviour shared by the OSD, notifications, clipboard, launcher and session.
    property string osdPosition: defaultValues.osdPosition
    property int osdTimeout: defaultValues.osdTimeout
    property string osdMonitor: defaultValues.osdMonitor
    property int osdMargins: defaultValues.osdMargins
    property string osdLayer: defaultValues.osdLayer
    property int toastTimeout: defaultValues.toastTimeout
    property int toastMaxVisible: defaultValues.toastMaxVisible
    property string toastPosition: defaultValues.toastPosition
    property bool toastImages: defaultValues.toastImages
    property string notificationBlocklist: defaultValues.notificationBlocklist
    property string notificationRules: defaultValues.notificationRules
    property var notificationAppRules: []
    property bool quietHoursEnabled: defaultValues.quietHoursEnabled
    property string quietHoursStart: defaultValues.quietHoursStart
    property string quietHoursEnd: defaultValues.quietHoursEnd
    property bool notificationHistory: defaultValues.notificationHistory
    property bool clipboardAutoPaste: defaultValues.clipboardAutoPaste
    property int clipboardRetention: defaultValues.clipboardRetention
    property bool clipboardPaused: defaultValues.clipboardPaused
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
    property bool powerConfirmActions: defaultValues.powerConfirmActions
    property string powerBeforeHook: defaultValues.powerBeforeHook
    property string powerAfterHook: defaultValues.powerAfterHook

    // Fresh copies for load/reset so mutating a layout never edits the table.
    function defaults() {
        var copy = {};
        for (var key in root.defaultValues)
            copy[key] = root.defaultValues[key];
        copy.theme = ({});
        copy.layout = BarLayout.cleanLayout(root.defaultValues.layout);
        copy.monitorLayouts = ({});
        copy.widgets = [];
        copy.layoutPresets = [];
        copy.customModules = [];
        copy.notificationAppRules = [];
        return copy;
    }

    // Split a command line into argv without invoking a shell. Single and
    // double quotes group words, backslashes escape the next character outside
    // single quotes, and an empty quoted argument is kept. An empty setting
    // falls back to the shipped default instead of launching nothing.
    function splitCommand(value) {
        var args = [];
        var current = "";
        var quote = "";
        var escaped = false;
        var hasToken = false;

        for (var i = 0; i < value.length; i++) {
            var ch = value.charAt(i);
            if (quote === "'") {
                if (ch === "'")
                    quote = "";
                else
                    current += ch;
                continue;
            }
            if (escaped) {
                current += ch;
                escaped = false;
                continue;
            }
            if (ch === "\\") {
                escaped = true;
                hasToken = true;
                continue;
            }
            if (quote === "\"") {
                if (ch === "\"")
                    quote = "";
                else
                    current += ch;
                continue;
            }
            if (ch === "'" || ch === "\"") {
                quote = ch;
                hasToken = true;
                continue;
            }
            if (/\s/.test(ch)) {
                if (hasToken) {
                    args.push(current);
                    current = "";
                    hasToken = false;
                }
                continue;
            }
            current += ch;
            hasToken = true;
        }

        if (escaped)
            current += "\\";
        if (hasToken)
            args.push(current);
        return args;
    }

    function terminalCommand() {
        var value = typeof root.terminal === "string" ? root.terminal.trim() : "";
        if (value === "")
            value = root.defaultValues.terminal;
        return root.splitCommand(value);
    }

    // Layout helpers -----------------------------------------------------
    function layoutFor(monitorName) {
        return root.resolveLayout(monitorName, {});
    }

    // Resolve one layout, following `extends` until it reaches the default
    // layout. `seen` breaks inheritance cycles instead of recursing forever.
    function resolveLayout(monitorName, seen) {
        var override = monitorName && root.monitorLayouts
                ? root.monitorLayouts[monitorName] : null;
        if (!override || typeof override !== "object")
            return BarLayout.cleanLayout(root.layout);
        if (!override.extends)
            return BarLayout.cleanLayout(override);
        var parentName = override.extends === "*" ? "" : override.extends;
        if (parentName === monitorName || seen[monitorName] === true)
            return BarLayout.cleanLayout(root.layout);
        var nextSeen = {};
        for (var name in seen)
            nextSeen[name] = true;
        nextSeen[monitorName] = true;
        return BarLayout.mergeLayout(root.resolveLayout(parentName, nextSeen), override);
    }

    function hasOverride(monitorName) {
        return !!(monitorName && root.monitorLayouts
                  && root.monitorLayouts[monitorName]);
    }

    // Desktop visualizer records. A monitor without a record draws nothing.
    function desktopCavaFor(monitorName) {
        return !!(monitorName && root.desktopCavaDisplays
                  && root.desktopCavaDisplays[monitorName])
               ? root.desktopCavaDisplays[monitorName] : null;
    }

    // Replace one display record; every other display keeps its settings.
    function setDesktopCava(monitorName, record) {
        if (!monitorName)
            return;
        var all = {};
        for (var key in root.desktopCavaDisplays)
            all[key] = root.desktopCavaDisplays[key];
        all[monitorName] = DesktopCavaConfig.clean(record);
        root.desktopCavaDisplays = all;
        root.save();
    }

    // True when making `parentName` the parent of `monitorName` would create
    // an inheritance loop. The resolver already falls back on cycles, but the
    // editor should not offer a choice that silently does nothing.
    function wouldCycle(monitorName, parentName) {
        if (!monitorName || !parentName || parentName === "*")
            return false;
        var seen = {};
        var current = parentName;
        while (current && current !== "*") {
            if (current === monitorName)
                return true;
            if (seen[current])
                return false;
            seen[current] = true;
            var override = root.monitorLayouts ? root.monitorLayouts[current] : null;
            if (!override || typeof override.extends !== "string")
                return false;
            current = override.extends;
        }
        return false;
    }

    // Re-point an existing override at another parent. The monitor's current
    // resolved layout is kept; only the stored diff changes, so switching
    // parents never drops zones. Returns false for a missing override or a
    // parent that would create a cycle.
    function setLayoutParent(monitorName, parentName) {
        if (!monitorName || monitorName === "*" || !root.hasOverride(monitorName))
            return false;
        var next = parentName === "" ? "*" : parentName;
        if (next !== "*" && root.wouldCycle(monitorName, next))
            return false;
        var full = root.layoutFor(monitorName);
        var parent = root.resolveLayout(next === "*" ? "" : next, {});
        var stored = BarLayout.reduceToParent(full, parent);
        stored.extends = next;
        var all = {};
        for (var key in root.monitorLayouts)
            all[key] = root.monitorLayouts[key];
        all[monitorName] = stored;
        root.monitorLayouts = all;
        root.save();
        return true;
    }

    function setLayoutFor(monitorName, nextLayout) {
        var cleaned = BarLayout.cleanLayout(nextLayout);
        if (!monitorName || monitorName === "*") {
            root.layout = cleaned;
        } else {
            var all = {};
            for (var key in root.monitorLayouts)
                all[key] = root.monitorLayouts[key];
            var existing = all[monitorName];
            // New overrides inherit the default layout; later edits only store
            // the zones that differ from the inherited parent.
            var parentName = existing && typeof existing.extends === "string"
                    ? existing.extends : "*";
            if (existing && existing.extends === undefined)
                parentName = null;
            if (parentName !== null) {
                var parent = root.resolveLayout(parentName === "*" ? "" : parentName, {});
                var stored = BarLayout.reduceToParent(cleaned, parent);
                stored.extends = parentName;
                all[monitorName] = stored;
            } else {
                all[monitorName] = cleaned;
            }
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

    // Cross-zone drop appends to the target zone; within-zone order is still
    // handled by moveModuleTo above.
    function moveModuleBetween(monitorName, fromZone, from, toZone) {
        if (fromZone === toZone)
            return;
        var next = root.layoutFor(monitorName);
        var source = next[fromZone];
        if (!source || from < 0 || from >= source.length)
            return;
        var target = next[toZone];
        if (!target)
            return;
        target.push(source.splice(from, 1)[0]);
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

    // Layout presets -----------------------------------------------------
    function cleanLayoutPreset(raw) {
        if (!raw || typeof raw !== "object" || typeof raw.name !== "string")
            return null;
        var name = raw.name.trim();
        if (name === "")
            return null;
        return {
            "id": typeof raw.id === "string" && raw.id !== ""
                  ? raw.id : "preset-" + Date.now(),
            "name": name,
            "layout": BarLayout.cleanLayout(raw.layout)
        };
    }

    // Capture the resolved layout of `monitorName` ("" for the default one)
    // under a name. Returns the new preset id.
    function saveLayoutPreset(name, monitorName) {
        var trimmed = typeof name === "string" ? name.trim() : "";
        if (trimmed === "")
            trimmed = "Preset " + (root.layoutPresets.length + 1);
        var preset = {
            "id": "preset-" + Date.now() + "-" + Math.floor(Math.random() * 1000),
            "name": trimmed,
            "layout": BarLayout.clone(root.layoutFor(monitorName))
        };
        var next = root.layoutPresets.slice();
        next.push(preset);
        root.layoutPresets = next;
        root.save();
        return preset.id;
    }

    function applyLayoutPreset(id, monitorName) {
        for (var i = 0; i < root.layoutPresets.length; i++) {
            if (root.layoutPresets[i].id !== id)
                continue;
            root.setLayoutFor(monitorName, root.layoutPresets[i].layout);
            return true;
        }
        return false;
    }

    function renameLayoutPreset(id, name) {
        var trimmed = typeof name === "string" ? name.trim() : "";
        if (trimmed === "")
            return false;
        var next = root.layoutPresets.slice();
        for (var i = 0; i < next.length; i++) {
            if (next[i].id === id) {
                next[i] = { "id": next[i].id, "name": trimmed,
                            "layout": next[i].layout };
                root.layoutPresets = next;
                root.save();
                return true;
            }
        }
        return false;
    }

    function removeLayoutPreset(id) {
        root.layoutPresets = root.layoutPresets.filter(function (preset) {
            return preset.id !== id;
        });
        root.save();
    }

    // Group containers ----------------------------------------------------
    function addGroupChild(monitorName, zone, groupIndex, type) {
        if (!BarLayout.canGroup(type))
            return;
        var next = root.layoutFor(monitorName);
        var group = next[zone] ? next[zone][groupIndex] : null;
        if (!group || group.type !== "group")
            return;
        group.children = (group.children || []).concat([BarLayout.make(type)]);
        root.setLayoutFor(monitorName, next);
    }

    function removeGroupChild(monitorName, zone, groupIndex, childIndex) {
        var next = root.layoutFor(monitorName);
        var group = next[zone] ? next[zone][groupIndex] : null;
        if (!group || group.type !== "group" || !group.children
                || childIndex < 0 || childIndex >= group.children.length)
            return;
        group.children.splice(childIndex, 1);
        root.setLayoutFor(monitorName, next);
    }

    function moveGroupChild(monitorName, zone, groupIndex, from, to) {
        var next = root.layoutFor(monitorName);
        var group = next[zone] ? next[zone][groupIndex] : null;
        if (!group || group.type !== "group" || !group.children)
            return;
        var list = group.children;
        if (from < 0 || from >= list.length)
            return;
        to = Math.max(0, Math.min(list.length - 1, to));
        if (to === from)
            return;
        var item = list.splice(from, 1)[0];
        list.splice(to, 0, item);
        root.setLayoutFor(monitorName, next);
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

    // App notification rules --------------------------------------------
    // The notifications page edits these as cards. The older line-based
    // notificationRules text stays as a fallback for apps no card matches.
    function cleanNotificationAppRule(raw) {
        if (!raw || typeof raw !== "object")
            return null;
        var pattern = typeof raw.pattern === "string" ? raw.pattern.trim() : "";
        if (pattern === "")
            return null;
        var mode = raw.mode === "quiet" || raw.mode === "block" ? raw.mode : "allow";
        var urgency = raw.urgency === "low" || raw.urgency === "normal"
                      || raw.urgency === "critical" ? raw.urgency : "";
        var sound = raw.sound === "on" ? "on" : "";
        var snoozeUntil = typeof raw.snoozeUntil === "number"
                          && isFinite(raw.snoozeUntil) && raw.snoozeUntil > 0
                          ? Math.round(raw.snoozeUntil) : 0;
        return {
            "id": typeof raw.id === "string" && raw.id !== ""
                  ? raw.id : "apprule-" + Date.now() + "-" + Math.round(Math.random() * 9999),
            "pattern": pattern,
            "mode": mode,
            "urgency": urgency,
            "sound": sound,
            "snoozeUntil": snoozeUntil
        };
    }

    function addNotificationAppRule(pattern) {
        var text = typeof pattern === "string" ? pattern.trim() : "";
        if (text === "")
            return "";
        for (var i = 0; i < root.notificationAppRules.length; i++) {
            if (String(root.notificationAppRules[i].pattern).toLowerCase()
                    === text.toLowerCase())
                return root.notificationAppRules[i].id;
        }
        var next = root.notificationAppRules.slice();
        next.push(root.cleanNotificationAppRule({
            "pattern": text,
            "mode": "allow",
            "urgency": "",
            "sound": "",
            "snoozeUntil": 0
        }));
        root.notificationAppRules = next;
        root.save();
        return next[next.length - 1].id;
    }

    function updateNotificationAppRule(id, patch) {
        var next = [];
        for (var i = 0; i < root.notificationAppRules.length; i++) {
            if (root.notificationAppRules[i].id !== id) {
                next.push(root.notificationAppRules[i]);
                continue;
            }
            var merged = {};
            for (var key in root.notificationAppRules[i])
                merged[key] = root.notificationAppRules[i][key];
            for (var changed in patch)
                merged[changed] = patch[changed];
            var cleaned = root.cleanNotificationAppRule(merged);
            if (cleaned)
                next.push(cleaned);
        }
        root.notificationAppRules = next;
        root.save();
    }

    function removeNotificationAppRule(id) {
        root.notificationAppRules = root.notificationAppRules.filter(function (rule) {
            return rule.id !== id;
        });
        root.save();
    }

    function snoozeNotificationAppRule(id, minutes) {
        root.updateNotificationAppRule(id, {
            "snoozeUntil": Date.now() + Math.max(1, minutes) * 60000
        });
    }

    function resumeNotificationAppRule(id) {
        root.updateNotificationAppRule(id, { "snoozeUntil": 0 });
    }

    // Forwarded to ThemeController.
    function isHexColor() { return themeController.isHexColor.apply(themeController, arguments); }
    function baseColor() { return themeController.baseColor.apply(themeController, arguments); }
    function colorValue() { return themeController.colorValue.apply(themeController, arguments); }
    function previewColor() { return themeController.previewColor.apply(themeController, arguments); }
    function setColor() { return themeController.setColor.apply(themeController, arguments); }
    function previewClearColor() { return themeController.previewClearColor.apply(themeController, arguments); }
    function clearColor() { return themeController.clearColor.apply(themeController, arguments); }
    function resetColors() { return themeController.resetColors.apply(themeController, arguments); }
    function cleanTheme() { return themeController.cleanTheme.apply(themeController, arguments); }
    function parseFlatPalette() { return themeController.parseFlatPalette.apply(themeController, arguments); }
    function parseThemeData() { return themeController.parseThemeData.apply(themeController, arguments); }
    function parseThemeObject() { return themeController.parseThemeObject.apply(themeController, arguments); }
    function palettesDiffer() { return themeController.palettesDiffer.apply(themeController, arguments); }
    function applyThemeData() { return themeController.applyThemeData.apply(themeController, arguments); }
    function themeDisplayName() { return themeController.themeDisplayName.apply(themeController, arguments); }
    function themeSlug() { return themeController.themeSlug.apply(themeController, arguments); }
    function refreshThemes() { return themeController.refreshThemes.apply(themeController, arguments); }
    function consumeThemeList() { return themeController.consumeThemeList.apply(themeController, arguments); }
    function loadThemeFile() { return themeController.loadThemeFile.apply(themeController, arguments); }
    function selectTheme() { return themeController.selectTheme.apply(themeController, arguments); }
    function setThemeMode() { return themeController.setThemeMode.apply(themeController, arguments); }
    function themeById() { return themeController.themeById.apply(themeController, arguments); }
    function saveThemeAs() { return themeController.saveThemeAs.apply(themeController, arguments); }
    function deriveAccent() { return themeController.deriveAccent.apply(themeController, arguments); }
    function paletteFromMatugen() { return themeController.paletteFromMatugen.apply(themeController, arguments); }
    function wallpaperLabel() { return themeController.wallpaperLabel.apply(themeController, arguments); }
    function refreshWallpapers() { return themeController.refreshWallpapers.apply(themeController, arguments); }
    function consumeWallpapers() { return themeController.consumeWallpapers.apply(themeController, arguments); }
    function matugenArguments() { return themeController.matugenArguments.apply(themeController, arguments); }
    function generateMatugen() { return themeController.generateMatugen.apply(themeController, arguments); }
    function matugenFailed() { return themeController.matugenFailed.apply(themeController, arguments); }
    function parseMatugenOutput() { return themeController.parseMatugenOutput.apply(themeController, arguments); }
    function finishMatugenDark() { return themeController.finishMatugenDark.apply(themeController, arguments); }
    function finishMatugenLight() { return themeController.finishMatugenLight.apply(themeController, arguments); }

    // Persistence --------------------------------------------------------
    function apply(raw) {
        var data = null;
        var parsed = true;
        try {
            data = JSON.parse(raw);
        } catch (error) {
            parsed = false;
            data = null;
        }

        if (!parsed) {
            root.reportDiagnostics([{
                key: "(file)", kind: "parse",
                message: "settings.json is not valid JSON; using defaults"
            }]);
            Theme.applyOverrides({});
            root.loaded = true;
            return;
        }

        if (data === null || typeof data !== "object" || Array.isArray(data)) {
            root.diagnostics = [];
            Theme.applyOverrides({});
            root.loaded = true;
            return;
        }

        // The catalog reports instead of silently clamping: unknown keys,
        // wrong types, out-of-range numbers and invalid choices all end up in
        // root.diagnostics. Values it returns are always safe to apply.
        var checked = Catalog.validateAll(data);
        root.reportDiagnostics(checked.diagnostics);

        var values = checked.values;
        for (var key in values) {
            if (key === "layout")
                root.layout = BarLayout.cleanLayout(values[key]);
            else if (key === "monitorLayouts") {
                var overrides = {};
                for (var name in values[key])
                    overrides[name] = BarLayout.cleanOverride(values[key][name]);
                root.monitorLayouts = overrides;
            } else if (key === "desktopCavaDisplays") {
                root.desktopCavaDisplays = DesktopCavaConfig.cleanMap(values[key]);
            } else if (key === "customModules") {
                var modules = [];
                for (var m = 0; m < values[key].length; m++) {
                    var custom = root.cleanCustomModule(values[key][m]);
                    if (custom)
                        modules.push(custom);
                }
                root.customModules = modules;
            } else if (key === "notificationAppRules") {
                var appRules = [];
                for (var r = 0; r < values[key].length; r++) {
                    var appRule = root.cleanNotificationAppRule(values[key][r]);
                    if (appRule)
                        appRules.push(appRule);
                }
                root.notificationAppRules = appRules;
            } else if (key === "theme") {
                root.theme = root.cleanTheme(values[key]);
            } else if (key === "widgets") {
                var widgets = [];
                for (var w = 0; w < values[key].length; w++) {
                    var widget = BarLayout.cleanWidget(values[key][w]);
                    if (widget)
                        widgets.push(widget);
                }
                root.widgets = widgets;
            } else if (key === "layoutPresets") {
                var presets = [];
                for (var p = 0; p < values[key].length; p++) {
                    var preset = root.cleanLayoutPreset(values[key][p]);
                    if (preset)
                        presets.push(preset);
                }
                root.layoutPresets = presets;
            } else {
                root[key] = values[key];
            }
        }
        // Base palette first (async, from themes/), then manual overrides.
        root.loadThemeFile();
        root.loaded = true;
    }

    // Mirror accessibility settings into the Theme singleton. Called by the
    // property handlers below, so loading settings.json, resetting a section
    // and every stepper/toggle tick all take effect immediately.
    function syncAccessibility() {
        Theme.fontScale = root.fontScale;
        Theme.reduceMotion = root.reduceMotion;
        Theme.highContrast = root.highContrast;
    }

    onFontScaleChanged: root.syncAccessibility()
    onReduceMotionChanged: root.syncAccessibility()
    onHighContrastChanged: root.syncAccessibility()

    function reportDiagnostics(list) {
        root.diagnostics = list;
        for (var i = 0; i < list.length; i++)
            console.warn("settings.json: " + list[i].message);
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
        for (var key in keys) {
            // Secrets live in SecretsStore; the catalog still validates the
            // key (for migration and diagnostics) but it is never written here.
            if (Catalog.isSecret(key))
                continue;
            payload[key] = root[key];
        }
        file.setText(JSON.stringify(payload, null, 2));
    }

    function reset() {
        var fallback = root.defaults();
        for (var key in fallback)
            root[key] = fallback[key];
        root.loadThemeFile();
        root.save();
    }

    // Per-section reset. Secrets are skipped: their value lives in
    // SecretsStore and clearing a credential is never part of resetting a
    // group of ordinary rows.
    function resetKeys(keys) {
        var fallback = root.defaults();
        var changed = false;
        for (var i = 0; i < keys.length; i++) {
            var key = keys[i];
            if (Catalog.isSecret(key) || !(key in fallback))
                continue;
            root[key] = fallback[key];
            changed = true;
        }
        if (changed)
            root.save();
        return changed;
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

    Component.onCompleted: {
        root.syncAccessibility();
    }
}
