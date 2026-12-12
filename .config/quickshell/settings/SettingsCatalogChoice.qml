import QtQuick

// Mutually exclusive buttons for a small set of values.
Row {
    id: control

    property var settings: null
    property var entry: null

    spacing: 6

    Repeater {
        model: entry && entry.choices ? entry.choices : []

        delegate: SettingsChoiceButton {
            label: modelData.label
            selected: control.settings && control.entry
                      && control.settings[control.entry.key] === modelData.value
            onClicked: {
                if (!control.settings || !control.entry)
                    return;
                control.settings[control.entry.key] = modelData.value;
                control.settings.save();
            }
        }
    }
}
