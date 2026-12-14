// One table for every persisted shell setting.
//
// SettingsStore reads defaults and validation bounds from here,
// SettingsCatalogRows renders the simple pages from it, and
// scripts/gen-settings-docs.js writes docs/SETTINGS.md from it. Adding a
// setting means adding one entry and the matching typed property in
// SettingsStore; it never means editing three separate tables again.
//
// Entry fields:
//   key         settings.json key, also the SettingsStore property name
//   type        int | real | bool | string | enum | object | array
//   default     shipped value (objects/arrays are replaced with fresh copies)
//   min, max    numeric bounds; out-of-range values are clamped and reported
//   step        stepper increment in the settings UI
//   suffix      unit shown after a number in the settings UI
//   page        settings page id from `pages` below
//   group       section heading inside that page; sections follow first-use order
//   label       row label in the settings UI and the docs table
//   description one-line explanation, shown under the label
//   control     toggle | stepper | percent | choice | text | select
//   choices     [{ value, label }] for enum / choice / select controls
//   placeholder empty text-field hint
//   visibleWhen { key, not } hides a row when another setting equals `not`
//   ui          false keeps the key out of the generated rows
//   secret      true routes the value to SecretsStore, never settings.json
//   special     layout-shaped data cleaned by SettingsStore instead of here

// Settings window navigation. Pages are rendered in this order; entries pick
// their page with the `page` field, so every visible setting has exactly one
// home and no page has to repeat a group list by hand.
var pages = [
    { id: "appearance", label: "Appearance", glyph: "\uf1fc", nav: "Shell",
      description: "Bar shape, spacing and margins." },
    { id: "accessibility", label: "Accessibility", glyph: "\uf29a", nav: "Shell",
      description: "Text scale, motion and contrast." },
    { id: "bar", label: "Bar", glyph: "\uf00a", nav: "Shell",
      description: "Zone layout, module overrides and bar behaviour." },
    { id: "notifications", label: "Notifications", glyph: "\uf0f3", nav: "Shell",
      description: "Popup timing, filtering rules and the inbox." },
    { id: "panels", label: "Panels", glyph: "\uf009", nav: "Shell",
      description: "Panel surface, on-screen display and clipboard." },
    { id: "launcher", label: "Launcher", glyph: "\uf303", nav: "Shell",
      description: "Search width, terminal and launch ranking." },
    { id: "session", label: "Session", glyph: "\uf011", nav: "System",
      description: "Power menu, idle inhibition and night light." },
    { id: "weather", label: "Weather", glyph: "\uf0c2", nav: "System",
      description: "Forecast provider, units and calendar region." },
    { id: "updates", label: "Updates", glyph: "\uf021", nav: "System",
      description: "Package checks and the update module default." },
    { id: "colors", label: "Colors", glyph: "\uf043", nav: "Theme",
      description: "Palette overrides, theme files and Matugen." }
];

var entries = [
    // Bar geometry -------------------------------------------------------
    {
        key: "barHeight", type: "int", default: 44, min: 24, max: 80,
        step: 2, suffix: " px", page: "appearance", group: "Bar shape",
        label: "Bar height", description: "Height of the bar",
        control: "stepper"
    },
    {
        key: "marginTop", type: "int", default: 14, min: 0, max: 200,
        step: 1, suffix: " px", page: "appearance", group: "Margins",
        label: "Top margin", description: "Gap above the bar",
        control: "stepper"
    },
    {
        key: "marginLeft", type: "int", default: 14, min: 0, max: 200,
        step: 1, suffix: " px", page: "appearance", group: "Margins",
        label: "Left margin", control: "stepper"
    },
    {
        key: "marginRight", type: "int", default: 14, min: 0, max: 200,
        step: 1, suffix: " px", page: "appearance", group: "Margins",
        label: "Right margin", control: "stepper"
    },
    {
        key: "barRadius", type: "int", default: 13, min: 0, max: 40,
        step: 1, suffix: " px", page: "appearance", group: "Bar shape",
        label: "Corner radius", control: "stepper"
    },
    {
        key: "barPadding", type: "int", default: 12, min: 0, max: 40,
        step: 1, suffix: " px", page: "appearance", group: "Bar shape",
        label: "Bar padding",
        description: "Space between the bar edge and its modules",
        control: "stepper"
    },
    {
        key: "moduleSpacing", type: "int", default: 6, min: 0, max: 40,
        step: 1, suffix: " px", page: "appearance", group: "Bar shape",
        label: "Module spacing",
        description: "Default gap between modules in each zone",
        control: "stepper"
    },
    {
        key: "barOpacity", type: "real", default: 0.96, min: 0.3, max: 1,
        step: 5, suffix: "%", page: "appearance", group: "Bar shape",
        label: "Bar opacity", control: "percent"
    },
    {
        key: "barFloating", type: "bool", default: false, page: "appearance",
        group: "Bar shape", label: "Floating modules",
        description: "Give each module its own pill instead of one solid bar",
        control: "toggle"
    },

    // Accessibility ------------------------------------------------------
    {
        key: "fontScale", type: "real", default: 1, min: 0.8, max: 1.6,
        step: 5, suffix: "%", page: "accessibility", group: "Text",
        label: "Text scale",
        description: "Enlarge or shrink text across the bar, panels and settings",
        control: "percent"
    },
    {
        key: "reduceMotion", type: "bool", default: false,
        page: "accessibility", group: "Motion", label: "Reduce motion",
        description: "Make hover, popup and panel animations instant",
        control: "toggle"
    },
    {
        key: "highContrast", type: "bool", default: false,
        page: "accessibility", group: "Contrast", label: "High contrast",
        description: "Strengthen borders and muted text against the background",
        control: "toggle"
    },

    // Bar behaviour ------------------------------------------------------
    {
        key: "barAutoHide", type: "bool", default: false, page: "bar",
        group: "Bar behaviour", label: "Auto-hide",
        description: "Slide the bar away; touch the top edge to reveal it",
        control: "toggle"
    },
    {
        key: "barHideOnFullscreen", type: "bool", default: true,
        page: "bar", group: "Bar behaviour", label: "Hide on fullscreen",
        description: "Hide the bar while a window is fullscreen on its workspace",
        control: "toggle"
    },

    // Menus --------------------------------------------------------------
    {
        key: "panelBackdrop", type: "bool", default: false, page: "panels",
        group: "Panel surface", label: "Dim behind menus",
        description: "Darken the desktop behind the launcher and popouts",
        control: "toggle"
    },
    {
        key: "panelOpacity", type: "real", default: 0.985, min: 0.3,
        max: 1, step: 5, suffix: "%", page: "panels",
        group: "Panel surface", label: "Panel opacity", control: "percent"
    },

    // OSD ----------------------------------------------------------------
    {
        key: "osdPosition", type: "enum", default: "top-right",
        page: "panels", group: "On-screen display",
        label: "Position", control: "choice",
        choices: [
            { value: "top-left", label: "Top left" },
            { value: "top-right", label: "Top right" },
            { value: "bottom-left", label: "Bottom left" },
            { value: "bottom-right", label: "Bottom right" }
        ]
    },
    {
        key: "osdTimeout", type: "int", default: 1800, min: 500, max: 10000,
        step: 100, suffix: " ms", page: "panels", group: "On-screen display",
        label: "Hide delay", control: "stepper"
    },
    {
        key: "osdMonitor", type: "string", default: "pointer",
        page: "panels", group: "On-screen display",
        label: "Monitor",
        description: "pointer, focused, or a monitor name to pin it",
        control: "text", placeholder: "pointer"
    },
    {
        key: "osdMargins", type: "int", default: 10, min: 0, max: 200,
        step: 2, suffix: " px", page: "panels", group: "On-screen display",
        label: "Margin",
        description: "Gap between the OSD and the screen edge",
        control: "stepper"
    },
    {
        key: "osdLayer", type: "enum", default: "overlay", page: "panels",
        group: "On-screen display", label: "Layer", control: "choice",
        choices: [
            { value: "overlay", label: "Overlay" },
            { value: "top", label: "Top" }
        ]
    },

    // Notifications ------------------------------------------------------
    {
        key: "toastTimeout", type: "int", default: 5200, min: 1000, max: 30000,
        step: 500, suffix: " ms", page: "notifications", group: "Popups",
        label: "Popup timeout",
        description: "How long a popup stays before moving to the inbox",
        control: "stepper"
    },
    {
        key: "toastImages", type: "bool", default: true, page: "notifications",
        group: "Popups", label: "Show artwork",
        description: "Artwork and app icons in popups", control: "toggle"
    },
    {
        key: "toastMaxVisible", type: "int", default: 4, min: 1, max: 10,
        step: 1, page: "notifications", group: "Popups", label: "Maximum popups",
        description: "Older popups drop off first; the inbox keeps them",
        control: "stepper"
    },
    {
        key: "toastPosition", type: "enum", default: "top-right",
        page: "notifications", group: "Popups", label: "Corner", control: "choice",
        choices: [
            { value: "top-left", label: "Top left" },
            { value: "top-right", label: "Top right" },
            { value: "bottom-left", label: "Bottom left" },
            { value: "bottom-right", label: "Bottom right" }
        ]
    },
    {
        key: "notificationBlocklist", type: "string", default: "",
        page: "notifications", group: "Filtering", label: "Blocked apps",
        description: "Comma-separated app names that never notify",
        control: "text", placeholder: "discord, spotify"
    },
    {
        key: "notificationRules", type: "string", default: "",
        page: "notifications", group: "Filtering", label: "Per-app rules",
        description: "One per line, \"app = block\" or \"app = quiet\"; quiet keeps the inbox row but skips the popup. * matches anything",
        control: "text", placeholder: "discord = quiet"
    },
    {
        key: "notificationAppRules", type: "array", default: [],
        page: "notifications", group: "Filtering", label: "App rule editor",
        description: "Structured rules from the app rule editor; matched before the text rules",
        ui: false, special: true
    },
    {
        key: "quietHoursEnabled", type: "bool", default: false,
        page: "notifications", group: "Filtering", label: "Quiet hours",
        description: "Suppress popups between the times below; critical alerts still show",
        control: "toggle"
    },
    {
        key: "quietHoursStart", type: "string", default: "22:00",
        page: "notifications", group: "Filtering", label: "Quiet from",
        description: "24-hour time, e.g. 22:00",
        control: "text", placeholder: "22:00",
        visibleWhen: { key: "quietHoursEnabled", not: false }
    },
    {
        key: "quietHoursEnd", type: "string", default: "07:00",
        page: "notifications", group: "Filtering", label: "Quiet until",
        description: "24-hour time; a range can cross midnight",
        control: "text", placeholder: "07:00",
        visibleWhen: { key: "quietHoursEnabled", not: false }
    },
    {
        key: "notificationHistory", type: "bool", default: true,
        page: "notifications", group: "Inbox", label: "Keep history",
        description: "Restore the inbox after a shell restart", control: "toggle"
    },

    // Clipboard ----------------------------------------------------------
    {
        key: "clipboardAutoPaste", type: "bool", default: false,
        page: "panels", group: "Clipboard", label: "Paste after selecting",
        description: "Type the copied item into the focused window (needs wtype)",
        control: "toggle"
    },
    {
        key: "clipboardRetention", type: "int", default: 200,
        min: 10, max: 750, step: 10, page: "panels", group: "Clipboard",
        label: "History size",
        description: "How many copies cliphist keeps; restart watchers apply it",
        control: "stepper"
    },
    {
        key: "clipboardPaused", type: "bool", default: false,
        page: "panels", group: "Clipboard", label: "Pause recording",
        description: "Stop the clipboard watchers until switched back on",
        control: "toggle"
    },

    // Power menu ---------------------------------------------------------
    {
        key: "powerLockCommand", type: "string",
        default: "loginctl lock-session", page: "session", group: "Power menu", label: "Lock",
        description: "Command run by the lock button", control: "text",
        placeholder: "loginctl lock-session"
    },
    {
        key: "powerLogoutCommand", type: "string", default: "hyprshutdown",
        page: "session", group: "Power menu", label: "Logout",
        description: "Command run by the logout button", control: "text",
        placeholder: "hyprshutdown"
    },
    {
        key: "powerSleepCommand", type: "string",
        default: "systemctl suspend", page: "session", group: "Power menu", label: "Sleep",
        description: "Command run by the sleep button", control: "text",
        placeholder: "systemctl suspend"
    },
    {
        key: "powerRebootCommand", type: "string",
        default: "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'",
        page: "session", group: "Power menu", label: "Reboot",
        description: "Command run by the reboot button", control: "text",
        placeholder: "systemctl reboot"
    },
    {
        key: "powerShutdownCommand", type: "string",
        default: "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'",
        page: "session", group: "Power menu", label: "Shutdown",
        description: "Command run by the shutdown button", control: "text",
        placeholder: "systemctl poweroff"
    },
    {
        key: "powerConfirmActions", type: "bool", default: true,
        page: "session", group: "Power menu", label: "Confirm destructive actions",
        description: "Ask before logout, reboot and shutdown in the power menu",
        control: "toggle"
    },
    {
        key: "powerBeforeHook", type: "string", default: "",
        page: "session", group: "Power menu", label: "Before hook",
        description: "Command run before every power action, from any entry point",
        control: "text", placeholder: "notify-send 'Session action'"
    },
    {
        key: "powerAfterHook", type: "string", default: "",
        page: "session", group: "Power menu", label: "After hook",
        description: "Command run after every power action returns",
        control: "text", placeholder: "notify-send 'Session action finished'"
    },

    // Launcher -----------------------------------------------------------
    {
        key: "launcherWidth", type: "int", default: 640, min: 400, max: 1600,
        step: 20, suffix: " px", page: "launcher", group: "Launcher", label: "Launcher width",
        control: "stepper"
    },
    {
        key: "terminal", type: "string", default: "kitty", page: "launcher", group: "Launcher",
        label: "Terminal",
        description: "Terminal command with any arguments, e.g. kitty --class term",
        control: "text", placeholder: "kitty"
    },
    {
        key: "workspaceScroll", type: "bool", default: true, page: "bar",
        group: "Bar behaviour", label: "Workspace scroll",
        description: "Wheel over the bar or its spacers switches workspace",
        control: "toggle"
    },
    {
        key: "launcherCalculator", type: "bool", default: true, page: "launcher", group: "Launcher",
        label: "Calculator",
        description: "Type maths in the launcher; Enter copies the result",
        control: "toggle"
    },
    {
        key: "launcherUsageRanking", type: "bool", default: true,
        page: "launcher", group: "Launcher", label: "Rank by usage",
        description: "Move frequently launched apps to the top", control: "toggle"
    },

    // Idle ---------------------------------------------------------------
    {
        key: "idleInhibitOnPlayback", type: "bool", default: true, page: "session", group: "Idle",
        label: "Inhibit while playing",
        description: "Keep the screen awake while media is playing",
        control: "toggle"
    },

    // Night light --------------------------------------------------------
    {
        key: "nightLightEnabled", type: "bool", default: false,
        page: "session", group: "Night light", label: "Enable",
        description: "Warm the screen through hyprsunset", control: "toggle"
    },
    {
        key: "nightLightTemperature", type: "int", default: 4500,
        min: 1000, max: 6500, step: 100, suffix: " K", page: "session", group: "Night light",
        label: "Temperature",
        description: "Lower is warmer; 6500 K is neutral", control: "stepper"
    },

    // Calendar -----------------------------------------------------------
    {
        key: "calendarCountry", type: "string", default: "", page: "weather",
        group: "Calendar", label: "Holiday region",
        description: "Leave on Auto to follow the system locale", ui: false
    },

    // Weather ------------------------------------------------------------
    {
        key: "weatherProvider", type: "enum", default: "open-meteo",
        page: "weather", group: "Weather", label: "Provider",
        description: "Open-Meteo needs no account or key", control: "select",
        choices: [
            { value: "open-meteo", label: "Open-Meteo (no key)" },
            { value: "weatherapi", label: "WeatherAPI.com" },
            { value: "openweathermap", label: "OpenWeatherMap" }
        ]
    },
    {
        key: "weatherCity", type: "string", default: "", page: "weather", group: "Weather",
        label: "City", description: "Place name or postcode used for the forecast",
        control: "text", placeholder: "e.g. Berlin"
    },
    {
        key: "weatherApiKey", type: "string", default: "", page: "weather", group: "Weather",
        label: "API key",
        description: "Only needed for WeatherAPI.com or OpenWeatherMap",
        control: "text", placeholder: "provider API key", secret: true,
        visibleWhen: { key: "weatherProvider", not: "open-meteo" }
    },
    {
        key: "weatherUnits", type: "enum", default: "fahrenheit",
        page: "weather", group: "Weather", label: "Units", control: "choice",
        choices: [
            { value: "celsius", label: "°C" },
            { value: "fahrenheit", label: "°F" }
        ]
    },
    {
        key: "weatherRefreshMinutes", type: "int", default: 15, min: 5,
        max: 180, step: 5, suffix: " min", page: "weather", group: "Weather",
        label: "Refresh every", control: "stepper"
    },

    // Theme --------------------------------------------------------------
    {
        key: "themeName", type: "string", default: "", page: "colors",
        group: "Theme", label: "Theme",
        description: "Theme file in themes/; empty is Flory", ui: false
    },
    {
        key: "theme", type: "object", default: {}, page: "colors",
        group: "Theme", label: "Colour overrides",
        description: "Per-colour overrides layered on the selected theme",
        ui: false, special: true
    },
    {
        key: "themeMode", type: "enum", default: "dark",
        page: "colors", group: "Theme", label: "Palette mode", ui: false,
        choices: [
            { value: "dark", label: "Dark" },
            { value: "light", label: "Light" }
        ]
    },
    {
        key: "matugenScheme", type: "enum", default: "scheme-tonal-spot",
        page: "colors", group: "Theme", label: "Matugen scheme", ui: false,
        choices: [
            { value: "scheme-tonal-spot", label: "Tonal spot" },
            { value: "scheme-content", label: "Content" },
            { value: "scheme-expressive", label: "Expressive" },
            { value: "scheme-fidelity", label: "Fidelity" },
            { value: "scheme-vibrant", label: "Vibrant" },
            { value: "scheme-neutral", label: "Neutral" },
            { value: "scheme-monochrome", label: "Monochrome" },
            { value: "scheme-rainbow", label: "Rainbow" },
            { value: "scheme-fruit-salad", label: "Fruit salad" },
            { value: "scheme-smart", label: "Smart" }
        ]
    },

    // Widget defaults ----------------------------------------------------
    // Used by bar modules that have no per-instance override. Each one is
    // mirrored in BarLayout.optionCatalog and editable from the module row.
    {
        key: "cavaBars", type: "int", default: 32, min: 8, max: 96,
        step: 2, page: "bar", group: "Widget defaults",
        label: "CAVA bands",
        description: "Default band count when a CAVA module has no override",
        control: "stepper"
    },
    {
        key: "cavaHeight", type: "int", default: 26, min: 8, max: 120,
        step: 2, suffix: " px", page: "bar", group: "Widget defaults",
        label: "CAVA height",
        description: "Default height when a CAVA module has no override",
        control: "stepper"
    },
    {
        key: "cavaStyle", type: "enum", default: "bars", page: "bar",
        group: "Widget defaults", label: "CAVA style",
        description: "Default visualiser when a CAVA module has no override",
        control: "choice",
        choices: [
            { value: "bars", label: "Bars" },
            { value: "wave", label: "Wave" }
        ]
    },
    {
        key: "cavaMirrored", type: "bool", default: false, page: "bar",
        group: "Widget defaults", label: "CAVA mirrored by default",
        control: "toggle"
    },
    {
        key: "cavaReversed", type: "bool", default: false, page: "bar",
        group: "Widget defaults", label: "CAVA reversed by default",
        control: "toggle"
    },
    {
        key: "cavaCentered", type: "bool", default: true, page: "bar",
        group: "Widget defaults", label: "CAVA centred by default",
        control: "toggle"
    },
    {
        key: "cavaShowWhenIdle", type: "bool", default: true, page: "bar",
        group: "Widget defaults", label: "CAVA when idle by default",
        control: "toggle"
    },
    // Desktop visualizer ---------------------------------------------------
    // A second Cava instance on the bottom layer, above the wallpaper and
    // below normal windows. It shares Cava.qml with the bar module.
    {
        key: "desktopCavaEnabled", type: "bool", default: false, page: "bar",
        group: "Desktop visualizer", label: "Enable",
        description: "Draw a Cava visualizer on the desktop wallpaper",
        control: "toggle"
    },
    {
        key: "desktopCavaBars", type: "int", default: 64, min: 8, max: 128,
        step: 2, page: "bar", group: "Desktop visualizer",
        label: "CAVA bands",
        description: "Band count; the cava feed provides 128",
        control: "stepper"
    },
    {
        key: "desktopCavaFullWidth", type: "bool", default: true,
        page: "bar", group: "Desktop visualizer", label: "Full width",
        description: "Stretch across the screen edge to edge; overrides bar width",
        control: "toggle"
    },
    {
        key: "desktopCavaBarWidth", type: "int", default: 10, min: 2,
        max: 80, step: 1, suffix: " px", page: "bar",
        group: "Desktop visualizer", label: "Bar width",
        description: "Width of each visualizer bar",
        control: "stepper",
        visibleWhen: { key: "desktopCavaFullWidth", not: true }
    },
    {
        key: "desktopCavaHeight", type: "int", default: 96, min: 8, max: 320,
        step: 2, suffix: " px", page: "bar",
        group: "Desktop visualizer", label: "Height",
        description: "Maximum visualizer height",
        control: "stepper"
    },
    {
        key: "desktopCavaStyle", type: "enum", default: "bars", page: "bar",
        group: "Desktop visualizer", label: "Style",
        control: "choice",
        choices: [
            { value: "bars", label: "Bars" },
            { value: "wave", label: "Wave" }
        ]
    },
    {
        key: "desktopCavaMirrored", type: "bool", default: false,
        page: "bar", group: "Desktop visualizer", label: "Mirrored",
        control: "toggle"
    },
    {
        key: "desktopCavaReversed", type: "bool", default: false,
        page: "bar", group: "Desktop visualizer", label: "Reversed",
        control: "toggle"
    },
    {
        key: "desktopCavaCentered", type: "bool", default: false,
        page: "bar", group: "Desktop visualizer", label: "Centred",
        description: "Grow around the middle instead of up from the bottom",
        control: "toggle"
    },
    {
        key: "desktopCavaShowWhenIdle", type: "bool", default: true,
        page: "bar", group: "Desktop visualizer", label: "Show when idle",
        control: "toggle"
    },
    {
        key: "desktopCavaMargin", type: "int", default: 32, min: 0, max: 500,
        step: 2, suffix: " px", page: "bar",
        group: "Desktop visualizer", label: "Bottom margin",
        description: "Gap between the visualizer and the screen edge",
        control: "stepper"
    },
    {
        key: "showClockSeconds", type: "bool", default: true, page: "bar",
        group: "Widget defaults", label: "Clock seconds by default",
        description: "Used by clock modules without their own override",
        control: "toggle"
    },
    {
        key: "clock24h", type: "bool", default: false, page: "bar",
        group: "Widget defaults", label: "24-hour clock by default",
        control: "toggle"
    },

    // Updates ------------------------------------------------------------
    {
        key: "updateIntervalMinutes", type: "int", default: 30, min: 1,
        max: 1440, step: 5, suffix: " min", page: "updates",
        group: "Package checks", label: "Check every",
        description: "Default interval; an update module can override it",
        control: "stepper"
    },
    {
        key: "hideUpdatesWhenZero", type: "bool", default: true,
        page: "updates", group: "Package checks", label: "Hide when zero",
        description: "Default visibility; an update module can override it",
        control: "toggle"
    },

    // Layout data --------------------------------------------------------
    {
        key: "layout", type: "object", default: {}, page: "bar",
        group: "Layout", label: "Fallback layout", ui: false, special: true
    },
    {
        key: "monitorLayouts", type: "object", default: {}, page: "bar",
        group: "Layout", label: "Per-monitor layouts",
        description: "Only the zones a monitor changes; extends the default layout",
        ui: false, special: true
    },
    {
        key: "widgets", type: "array", default: [], page: "bar",
        group: "Layout", label: "Saved widgets", ui: false, special: true
    },
    {
        key: "layoutPresets", type: "array", default: [], page: "bar",
        group: "Layout", label: "Layout presets", ui: false, special: true
    },
    {
        key: "customModules", type: "array", default: [], page: "bar",
        group: "Layout", label: "Custom modules", ui: false, special: true
    }
];

var _byKey = null;

function entryMap() {
    if (_byKey === null) {
        _byKey = {};
        for (var i = 0; i < entries.length; i++)
            _byKey[entries[i].key] = entries[i];
    }
    return _byKey;
}

function entry(key) {
    var map = entryMap();
    return map[key] ? map[key] : null;
}

function has(key) {
    return entry(key) !== null;
}

function isSecret(key) {
    var e = entry(key);
    return !!(e && e.secret);
}

// Fresh copies, so callers can mutate layouts without editing the table.
function clone(value) {
    if (Array.isArray(value))
        return value.slice();
    if (value && typeof value === "object") {
        var copy = {};
        for (var key in value)
            copy[key] = value[key];
        return copy;
    }
    return value;
}

function defaults() {
    var out = {};
    for (var i = 0; i < entries.length; i++)
        out[entries[i].key] = clone(entries[i].default);
    return out;
}

function ranges() {
    var out = {};
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (e.min !== undefined && e.max !== undefined)
            out[e.key] = [e.min, e.max];
    }
    return out;
}

function page(id) {
    for (var i = 0; i < pages.length; i++) {
        if (pages[i].id === id)
            return pages[i];
    }
    return null;
}

// Pages in navigation order. `nav` groups them under a sidebar heading.
function navGroups() {
    var seen = {};
    var out = [];
    for (var i = 0; i < pages.length; i++) {
        if (seen[pages[i].nav])
            continue;
        seen[pages[i].nav] = true;
        out.push(pages[i].nav);
    }
    return out;
}

function pagesForNav(name) {
    return pages.filter(function (p) { return p.nav === name; });
}

// Section order for one page follows first use in `entries`.
function groupsForPage(id, includeHidden) {
    var seen = {};
    var out = [];
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (e.page !== id || (e.ui === false && !includeHidden))
            continue;
        if (seen[e.group])
            continue;
        seen[e.group] = true;
        out.push(e.group);
    }
    return out;
}

function sectionsForPage(id) {
    var names = groupsForPage(id, false);
    var out = [];
    for (var i = 0; i < names.length; i++) {
        var items = entries.filter(function (e) {
            return e.page === id && e.group === names[i] && e.ui !== false;
        });
        if (items.length > 0)
            out.push({ title: names[i], items: items });
    }
    return out;
}

// Catalog integrity, used by the docs generator: a visible setting without a
// real page silently disappears from the window, so treat it as an error.
function catalogProblems() {
    var problems = [];
    for (var i = 0; i < entries.length; i++) {
        var e = entries[i];
        if (e.ui !== false && !page(e.page))
            problems.push(e.key + " has no valid page");
        if (!e.group)
            problems.push(e.key + " has no group");
    }
    return problems;
}

// Settings search: matches label, key, group and description. Rows hidden
// from the generated pages stay out of results too.
// A conditional row belongs on screen only while its visibleWhen rule holds.
// Search uses this too, so a hidden row never leaves an empty result section.
function isEntryVisible(entry, settings) {
    if (!entry)
        return false;
    var rule = entry.visibleWhen;
    if (!rule || !settings)
        return true;
    return settings[rule.key] !== rule.not;
}

function searchEntries(query, settings) {
    var needle = String(query || "").trim().toLowerCase();
    if (needle === "")
        return [];
    return entries.filter(function (e) {
        if (e.ui === false || !isEntryVisible(e, settings))
            return false;
        return String(e.label || "").toLowerCase().indexOf(needle) >= 0
            || String(e.key || "").toLowerCase().indexOf(needle) >= 0
            || String(e.group || "").toLowerCase().indexOf(needle) >= 0
            || String(e.description || "").toLowerCase().indexOf(needle) >= 0;
    });
}

function choices(key) {
    var e = entry(key);
    return e && e.choices ? e.choices : [];
}

function isPlainObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value);
}

// Validate one value against its entry.
// Returns { value, diagnostics: [{ key, kind, message }] }. The returned
// value is always safe to apply: unknown types fall back to the default and
// out-of-range numbers are clamped.
function validate(key, value) {
    var e = entry(key);
    var out = { value: value, diagnostics: [] };
    if (!e)
        return out;

    function reject() {
        out.value = clone(e.default);
        out.diagnostics.push({
            key: key, kind: "type",
            message: "Setting \"" + key + "\" should be " + describeType(e)
                     + "; using the default"
        });
        return out;
    }

    if (e.type === "int" || e.type === "real") {
        if (typeof value !== "number" || !isFinite(value))
            return reject();
        var number = e.type === "int" ? Math.round(value) : value;
        if (number < e.min || number > e.max) {
            out.value = Math.max(e.min, Math.min(e.max, number));
            out.diagnostics.push({
                key: key, kind: "range",
                message: "Setting \"" + key + "\" was " + number
                         + ", outside " + e.min + "–" + e.max
                         + "; using " + out.value
            });
            return out;
        }
        out.value = number;
        return out;
    }

    if (e.type === "bool") {
        if (typeof value !== "boolean")
            return reject();
        out.value = value;
        return out;
    }

    if (e.type === "string") {
        if (typeof value !== "string")
            return reject();
        out.value = value;
        return out;
    }

    if (e.type === "enum") {
        if (typeof value !== "string")
            return reject();
        var allowed = e.choices || [];
        for (var i = 0; i < allowed.length; i++) {
            if (allowed[i].value === value) {
                out.value = value;
                return out;
            }
        }
        out.value = e.default;
        out.diagnostics.push({
            key: key, kind: "choice",
            message: "Setting \"" + key + "\" was \"" + value
                     + "\", which is not a known choice; using \""
                     + e.default + "\""
        });
        return out;
    }

    if (e.type === "object") {
        if (!isPlainObject(value))
            return reject();
        out.value = value;
        return out;
    }

    if (e.type === "array") {
        if (!Array.isArray(value))
            return reject();
        out.value = value;
        return out;
    }

    return out;
}

function describeType(e) {
    if (e.type === "int" || e.type === "real")
        return "a number";
    if (e.type === "bool")
        return "true or false";
    if (e.type === "string")
        return "a string";
    if (e.type === "enum")
        return "one of: " + (e.choices || []).map(function (c) {
            return c.value;
        }).join(", ");
    if (e.type === "array")
        return "a list";
    if (e.type === "object")
        return "an object";
    return e.type;
}

// Validate a whole parsed settings file. Unknown keys are reported and
// dropped instead of being written back on the next save.
function validateAll(data) {
    var out = { values: {}, diagnostics: [] };
    if (!isPlainObject(data))
        return out;

    for (var key in data) {
        if (!has(key)) {
            out.diagnostics.push({
                key: key, kind: "unknown",
                message: "Unknown setting \"" + key + "\" was ignored"
            });
            continue;
        }
        var result = validate(key, data[key]);
        out.values[key] = result.value;
        for (var i = 0; i < result.diagnostics.length; i++)
            out.diagnostics.push(result.diagnostics[i]);
    }
    return out;
}
