import QtQuick

Column {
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
}
