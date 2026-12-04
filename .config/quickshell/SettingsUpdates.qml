import QtQuick

Column {
    property var panel
    width: parent ? parent.width : 0
    spacing: 2

    SettingsSectionTitle { title: "PACKAGE UPDATES" }

    SettingRow {
        width: parent.width
        label: "Check every"
        description: "How often the bar asks for the pending package count"
        SettingsStepper {
            value: panel.settings.updateIntervalMinutes
            minimum: 5
            maximum: 240
            step: 5
            suffix: " min"
            onMoved: function (value) {
                panel.settings.updateIntervalMinutes = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Hide when zero"
        description: "Show the update module only when packages are pending"
        Toggle {
            checked: panel.settings.hideUpdatesWhenZero
            onToggled: function (checked) {
                panel.settings.hideUpdatesWhenZero = checked;
                panel.settings.save();
            }
        }
    }

    Item { width: 1; height: 10 }

    Text {
        width: parent.width
        text: "Updates use the scripts bundled with the shell in quickshell/scripts"
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        lineHeight: 1.3
    }
}
