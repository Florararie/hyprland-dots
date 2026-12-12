import QtQuick
import "../components"

// Boolean row control driven by one SettingsCatalog entry.
Toggle {
    id: control

    property var settings: null
    property var entry: null

    checked: settings && entry ? settings[entry.key] === true : false
    accessibleName: entry ? entry.label : ""

    onToggled: function (checked) {
        if (!settings || !entry)
            return;
        settings[entry.key] = checked;
        settings.save();
    }
}
