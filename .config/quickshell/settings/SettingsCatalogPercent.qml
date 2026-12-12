import QtQuick

// Opacity-style row control: stored as 0..1, shown as a whole percentage.
SettingsStepper {
    id: control

    property var settings: null
    property var entry: null

    value: settings && entry ? Math.round(settings[entry.key] * 100) : 0
    minimum: entry ? Math.round(entry.min * 100) : 0
    maximum: entry ? Math.round(entry.max * 100) : 100
    step: entry && entry.step ? entry.step : 5
    suffix: "%"

    onMoved: function (value) {
        if (!settings || !entry)
            return;
        settings[entry.key] = value / 100;
        settings.save();
    }
}
