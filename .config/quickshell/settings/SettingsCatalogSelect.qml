import QtQuick

// Dropdown row control. The list is drawn by SettingsPanel, so the page has
// to hand us the panel as well as the settings store.
SettingsSelect {
    id: control

    property var settings: null
    property var entry: null
    property var settingsPanel: null

    panel: settingsPanel
    options: entry && entry.choices ? entry.choices : []
    value: settings && entry ? settings[entry.key] : ""

    onSelected: function (value) {
        if (!settings || !entry)
            return;
        settings[entry.key] = value;
        settings.save();
    }
}
