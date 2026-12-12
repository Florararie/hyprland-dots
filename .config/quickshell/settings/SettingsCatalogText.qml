import QtQuick

// Free-form string row control.
SettingsCommandField {
    id: control

    property var settings: null
    property var entry: null
    property var secrets: null

    readonly property bool isSecret: !!(entry && entry.secret)

    value: {
        if (!entry)
            return "";
        if (isSecret)
            return secrets ? secrets.value(entry.key) : "";
        return settings ? settings[entry.key] : "";
    }
    placeholder: entry && entry.placeholder ? entry.placeholder : ""

    onCommitted: function (value) {
        if (!entry)
            return;
        if (isSecret) {
            if (!secrets)
                return;
            secrets.setValue(entry.key, value);
            secrets.save();
            return;
        }
        if (!settings)
            return;
        settings[entry.key] = value;
        settings.save();
    }
}
