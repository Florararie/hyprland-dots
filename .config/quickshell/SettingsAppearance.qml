import QtQuick

Column {
    property var panel
    width: parent ? parent.width : 0
    spacing: 2

    SettingsSectionTitle { title: "BAR GEOMETRY" }

    SettingRow {
        width: parent.width
        label: "Bar height"
        description: "Height of the floating bar"
        SettingsStepper {
            value: panel.settings.barHeight
            minimum: 34
            maximum: 58
            step: 2
            suffix: " px"
            onMoved: function (value) {
                panel.settings.barHeight = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Top margin"
        description: "Gap above the bar"
        SettingsStepper {
            value: panel.settings.marginTop
            minimum: 0
            maximum: 60
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.marginTop = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Bottom margin"
        description: "Gap below bottom-placed OSDs"
        SettingsStepper {
            value: panel.settings.marginBottom
            minimum: 0
            maximum: 60
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.marginBottom = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Left margin"
        SettingsStepper {
            value: panel.settings.marginLeft
            minimum: 0
            maximum: 60
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.marginLeft = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Right margin"
        SettingsStepper {
            value: panel.settings.marginRight
            minimum: 0
            maximum: 60
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.marginRight = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Corner radius"
        SettingsStepper {
            value: panel.settings.barRadius
            minimum: 0
            maximum: 26
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.barRadius = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Bar padding"
        description: "Space between the bar edge and its modules"
        SettingsStepper {
            value: panel.settings.barPadding
            minimum: 4
            maximum: 28
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.barPadding = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Module spacing"
        description: "Default gap between modules in each zone"
        SettingsStepper {
            value: panel.settings.moduleSpacing
            minimum: 0
            maximum: 28
            step: 1
            suffix: " px"
            onMoved: function (value) {
                panel.settings.moduleSpacing = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Bar opacity"
        SettingsStepper {
            value: Math.round(panel.settings.barOpacity * 100)
            minimum: 55
            maximum: 100
            step: 5
            suffix: "%"
            onMoved: function (value) {
                panel.settings.barOpacity = value / 100;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Floating modules"
        description: "Give each module its own pill instead of one solid bar"
        Toggle {
            checked: panel.settings.barFloating
            onToggled: function (checked) {
                panel.settings.barFloating = checked;
                panel.settings.save();
            }
        }
    }

}
