import QtQuick

// Numeric row control driven by one SettingsCatalog entry.
SettingsStepper {
    id: control

    property var settings: null
    property var entry: null

    value: settings && entry ? Math.round(settings[entry.key]) : 0
    minimum: entry ? entry.min : 0
    maximum: entry ? entry.max : 100
    step: entry && entry.step ? entry.step : 1
    suffix: entry && entry.suffix ? entry.suffix : ""

    onMoved: function (value) {
        if (!settings || !entry)
            return;
        settings[entry.key] = value;
        settings.save();
    }
}
