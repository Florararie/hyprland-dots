import QtQuick

Column {
    id: behaviour

    property var panel
    width: parent ? parent.width : 0
    spacing: 2

    SettingsSectionTitle { title: "BAR" }

    SettingRow {
        width: parent.width
        label: "Auto-hide"
        description: "Slide the bar away; touch the top edge to reveal it"
        Toggle {
            checked: panel.settings.barAutoHide
            onToggled: function (checked) {
                panel.settings.barAutoHide = checked;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Hide on fullscreen"
        description: "Hide the bar while a window is fullscreen on its workspace"
        Toggle {
            checked: panel.settings.barHideOnFullscreen
            onToggled: function (checked) {
                panel.settings.barHideOnFullscreen = checked;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "MENUS" }

    SettingRow {
        width: parent.width
        label: "Menu backdrop"
        description: "Dim the desktop behind the launcher and menus"
        Toggle {
            checked: panel.settings.panelBackdrop
            onToggled: function (checked) {
                panel.settings.panelBackdrop = checked;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "OSD" }

    SettingRow {
        width: parent.width
        label: "OSD corner"
        Row {
            spacing: 6

            SettingsChoiceButton {
                label: "Top left"
                selected: panel.settings.osdPosition === "top-left"
                onClicked: {
                    panel.settings.osdPosition = "top-left";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Top right"
                selected: panel.settings.osdPosition === "top-right"
                onClicked: {
                    panel.settings.osdPosition = "top-right";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Bottom left"
                selected: panel.settings.osdPosition === "bottom-left"
                onClicked: {
                    panel.settings.osdPosition = "bottom-left";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Bottom right"
                selected: panel.settings.osdPosition === "bottom-right"
                onClicked: {
                    panel.settings.osdPosition = "bottom-right";
                    panel.settings.save();
                }
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "OSD hide delay"
        SettingsStepper {
            value: panel.settings.osdTimeout
            minimum: 700
            maximum: 6000
            step: 100
            suffix: " ms"
            onMoved: function (value) {
                panel.settings.osdTimeout = value;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "NOTIFICATIONS" }

    SettingRow {
        width: parent.width
        label: "Toast timeout"
        description: "How long a popup stays before moving to the inbox"
        SettingsStepper {
            value: panel.settings.toastTimeout
            minimum: 2000
            maximum: 15000
            step: 500
            suffix: " ms"
            onMoved: function (value) {
                panel.settings.toastTimeout = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Toast images"
        description: "Show artwork and app icons in popups"
        Toggle {
            checked: panel.settings.toastImages
            onToggled: function (checked) {
                panel.settings.toastImages = checked;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Maximum toasts"
        description: "Older popups drop off first; the inbox keeps them"
        SettingsStepper {
            value: panel.settings.toastMaxVisible
            minimum: 1
            maximum: 8
            step: 1
            onMoved: function (value) {
                panel.settings.toastMaxVisible = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Toast corner"
        Row {
            spacing: 6

            SettingsChoiceButton {
                label: "Top left"
                selected: panel.settings.toastPosition === "top-left"
                onClicked: {
                    panel.settings.toastPosition = "top-left";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Top right"
                selected: panel.settings.toastPosition === "top-right"
                onClicked: {
                    panel.settings.toastPosition = "top-right";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Bottom left"
                selected: panel.settings.toastPosition === "bottom-left"
                onClicked: {
                    panel.settings.toastPosition = "bottom-left";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "Bottom right"
                selected: panel.settings.toastPosition === "bottom-right"
                onClicked: {
                    panel.settings.toastPosition = "bottom-right";
                    panel.settings.save();
                }
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Blocked apps"
        description: "Comma-separated app names that never notify"
        SettingsCommandField {
            value: panel.settings.notificationBlocklist
            placeholder: "discord, spotify"
            onCommitted: function (value) {
                panel.settings.notificationBlocklist = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Keep history"
        description: "Restore the inbox after a shell restart"
        Toggle {
            checked: panel.settings.notificationHistory
            onToggled: function (checked) {
                panel.settings.notificationHistory = checked;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "POWER MENU" }

    SettingRow {
        width: parent.width
        label: "Lock"
        description: "Command run by the lock button"
        SettingsCommandField {
            value: panel.settings.powerLockCommand
            placeholder: "loginctl lock-session"
            onCommitted: function (value) {
                panel.settings.powerLockCommand = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Logout"
        description: "Command run by the logout button"
        SettingsCommandField {
            value: panel.settings.powerLogoutCommand
            placeholder: "hyprshutdown"
            onCommitted: function (value) {
                panel.settings.powerLogoutCommand = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Sleep"
        description: "Command run by the sleep button"
        SettingsCommandField {
            value: panel.settings.powerSleepCommand
            placeholder: "systemctl suspend"
            onCommitted: function (value) {
                panel.settings.powerSleepCommand = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Reboot"
        description: "Command run by the reboot button"
        SettingsCommandField {
            value: panel.settings.powerRebootCommand
            placeholder: "systemctl reboot"
            onCommitted: function (value) {
                panel.settings.powerRebootCommand = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Shutdown"
        description: "Command run by the shutdown button"
        SettingsCommandField {
            value: panel.settings.powerShutdownCommand
            placeholder: "systemctl poweroff"
            onCommitted: function (value) {
                panel.settings.powerShutdownCommand = value;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "LAUNCHER" }

    SettingRow {
        width: parent.width
        label: "Launcher width"
        SettingsStepper {
            value: panel.settings.launcherWidth
            minimum: 480
            maximum: 900
            step: 20
            suffix: " px"
            onMoved: function (value) {
                panel.settings.launcherWidth = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Terminal"
        description: "Terminal command with any arguments, e.g. kitty --class term"
        SettingsCommandField {
            value: panel.settings.terminal
            placeholder: "kitty"
            onCommitted: function (value) {
                panel.settings.terminal = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Workspace scroll"
        description: "Wheel over the workspace modules switches workspace"
        Toggle {
            checked: panel.settings.workspaceScroll
            onToggled: function (checked) {
                panel.settings.workspaceScroll = checked;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Calculator"
        description: "Type maths in the launcher; Enter copies the result"
        Toggle {
            checked: panel.settings.launcherCalculator
            onToggled: function (checked) {
                panel.settings.launcherCalculator = checked;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Rank by usage"
        description: "Move frequently launched apps to the top"
        Toggle {
            checked: panel.settings.launcherUsageRanking
            onToggled: function (checked) {
                panel.settings.launcherUsageRanking = checked;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "IDLE" }

    SettingRow {
        width: parent.width
        label: "Inhibit while playing"
        description: "Keep the screen awake while media is playing"
        Toggle {
            checked: panel.settings.idleInhibitOnPlayback
            onToggled: function (checked) {
                panel.settings.idleInhibitOnPlayback = checked;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "NIGHT LIGHT" }

    SettingRow {
        width: parent.width
        label: "Enable"
        description: "Warm the screen through hyprsunset"
        Toggle {
            checked: panel.settings.nightLightEnabled
            onToggled: function (checked) {
                panel.settings.nightLightEnabled = checked;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Temperature"
        description: "Lower is warmer; 6500 K is neutral"
        SettingsStepper {
            value: panel.settings.nightLightTemperature
            minimum: 1000
            maximum: 6500
            step: 100
            suffix: " K"
            onMoved: function (value) {
                panel.settings.nightLightTemperature = value;
                panel.settings.save();
            }
        }
    }

    SettingsDivider { }

    SettingsSectionTitle { title: "WEATHER" }

    SettingRow {
        width: parent.width
        label: "Provider"
        description: "Open-Meteo needs no account or key"
        SettingsSelect {
            // Qualified on purpose: the dropdown owns a `panel` property of
            // its own, so an unqualified `panel: panel` binds it to itself and
            // silently stays null.
            panel: behaviour.panel
            options: [
                { "value": "open-meteo", "label": "Open-Meteo (no key)" },
                { "value": "weatherapi", "label": "WeatherAPI.com" },
                { "value": "openweathermap", "label": "OpenWeatherMap" }
            ]
            value: behaviour.panel && behaviour.panel.settings
                   ? behaviour.panel.settings.weatherProvider : ""
            onSelected: function (value) {
                panel.settings.weatherProvider = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "City"
        description: "Place name or postcode used for the forecast"
        SettingsCommandField {
            value: panel.settings.weatherCity
            placeholder: "e.g. Berlin"
            onCommitted: function (value) {
                panel.settings.weatherCity = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "API key"
        description: "Only needed for WeatherAPI.com or OpenWeatherMap"
        visible: panel.settings.weatherProvider !== "open-meteo"
        SettingsCommandField {
            value: panel.settings.weatherApiKey
            placeholder: "provider API key"
            onCommitted: function (value) {
                panel.settings.weatherApiKey = value;
                panel.settings.save();
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Units"
        Row {
            spacing: 6

            SettingsChoiceButton {
                label: "°C"
                selected: panel.settings.weatherUnits === "celsius"
                onClicked: {
                    panel.settings.weatherUnits = "celsius";
                    panel.settings.save();
                }
            }

            SettingsChoiceButton {
                label: "°F"
                selected: panel.settings.weatherUnits === "fahrenheit"
                onClicked: {
                    panel.settings.weatherUnits = "fahrenheit";
                    panel.settings.save();
                }
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Refresh every"
        SettingsStepper {
            value: panel.settings.weatherRefreshMinutes
            minimum: 5
            maximum: 120
            step: 5
            suffix: " min"
            onMoved: function (value) {
                panel.settings.weatherRefreshMinutes = value;
                panel.settings.save();
            }
        }
    }

    Item { width: 1; height: 10 }

    Text {
        width: parent.width
        text: "Weather data comes from the selected provider. Open-Meteo is free and needs no account; the other two require an API key from their website."
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        lineHeight: 1.3
    }
}
