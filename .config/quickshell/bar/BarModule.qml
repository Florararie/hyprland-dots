import QtQuick
import Quickshell
import "./BarLayout.js" as BarLayout
import "../core"
import "../services"

// One instance of a bar module. The bar builds these from the saved layout,
// so the same type can appear more than once in any zone.
Item {
    id: root

    // Untyped to avoid a Bar -> BarSection -> BarModule -> Bar cycle.
    property var bar: null
    property var config: null
    property SettingsStore settings: null
    property ShellState state: null
    property MediaController media: null
    property var shellScreen: null

    readonly property string type: config ? config.type : ""
    readonly property bool flexible: type === "flex"
    // Set by modules that can hide themselves (e.g. updates at zero). A
    // hidden module takes no width and its wrapper drops out of the Row.
    property bool moduleHidden: false

    // Per-instance option first, then the shell-wide setting, then a fallback.
    function option(key, fallback) {
        var value = BarLayout.optionValue(root.config, root.type, key);
        return value === undefined ? fallback : value;
    }

    readonly property int clockSeconds: root.settings
                                        ? root.settings.showClockSeconds : true
    readonly property int clockHour24: root.settings
                                       ? root.settings.clock24h : false

    readonly property var customDefinition: {
        if (!root.settings || !root.settings.customModules || !root.config)
            return null;
        var id = root.config.customId || "";
        for (var i = 0; i < root.settings.customModules.length; i++) {
            if (root.settings.customModules[i].id === id)
                return root.settings.customModules[i];
        }
        return null;
    }

    // A hidden module (e.g. updates with no pending packages) contributes no
    // width, so the bar relayouts as if it were not there at all.
    implicitWidth: flexible || moduleHidden ? 0
                                            : content.item ? content.item.implicitWidth : 0
    implicitHeight: 30

    Loader {
        id: content
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.flexible
        sourceComponent: {
            switch (root.type) {
            case "launcher":      return launcherModule;
            case "workspaces":    return workspacesModule;
            case "title":         return titleModule;
            case "media":         return mediaModule;
            case "cava":          return cavaModule;
            case "idle":          return idleModule;
            case "clipboard":     return clipboardModule;
            case "emoji":         return emojiModule;
            case "weather":       return weatherModule;
            case "battery":       return batteryModule;
            case "nightlight":    return nightLightModule;
            case "cpu":           return cpuModule;
            case "ram":           return ramModule;
            case "storage":       return storageModule;
            case "netstat":       return netstatModule;
            case "tray":          return trayModule;
            case "updates":       return updatesModule;
            case "volume":        return volumeModule;
            case "network":       return networkModule;
            case "bluetooth":     return bluetoothModule;
            case "clock":         return clockModule;
            case "notifications": return notificationsModule;
            case "custom":        return customModule;
            case "divider":       return dividerModule;
            case "separator":     return separatorModule;
            case "space":         return spaceModule;
            default:              return null;
            }
        }
    }

    // Module implementations ---------------------------------------------
    Component {
        id: launcherModule

        BarButton {
            icon: "\uf303"
            iconSize: 16
            horizontalPadding: 8
            onClicked: root.bar.togglePanel("dashboard", root)
        }
    }

    Component {
        id: workspacesModule

        Workspaces {
            shellScreen: root.shellScreen
            settings: root.settings
            bridge: root.bar ? root.bar.bridge : null
        }
    }

    Component {
        id: titleModule

        WindowTitle {
            shellScreen: root.shellScreen
            showIcon: root.option("showIcon", true)
            maxWidth: root.option("maxWidth", 230)
        }
    }

    Component {
        id: mediaModule

        MediaWidget {
            media: root.media
            labelWidth: root.option("labelWidth", 150)
            onClicked: root.bar.togglePanel("media", root)
            onScrolled: function (delta) { root.media.cycle(delta); }
        }
    }

    Component {
        id: cavaModule

        Rectangle {
            // The floating bar already draws a pill per module, so the cava
            // box would otherwise show up as a box inside a box.
            readonly property bool bare: root.settings !== null
                                         && root.settings.barFloating

            visible: !cavaValue.hidden
            implicitWidth: cavaValue.hidden ? 0 : cavaValue.implicitWidth + 22
            implicitHeight: 32
            radius: Theme.buttonRadius
            color: bare ? "transparent" : Theme.overlay(0.022)
            border.width: bare ? 0 : 1
            border.color: Theme.overlay(0.045)

            Cava {
                id: cavaValue
                anchors.centerIn: parent
                readonly property bool hidden: !root.settings
                                                       ? false
                                                       : !root.settings.cavaShowWhenIdle
                                                         && !active
                bars: root.option("bands", root.settings ? root.settings.cavaBars : 32)
                maxHeight: root.option("height", root.settings ? root.settings.cavaHeight : 26)
                wave: root.option("style", root.settings ? root.settings.cavaStyle : "bars") === "wave"
                mirrored: root.option("mirrored", root.settings ? root.settings.cavaMirrored : false)
                reversed: root.option("reversed", root.settings ? root.settings.cavaReversed : false)
                centered: root.option("centered", root.settings ? root.settings.cavaCentered : true)
                showWhenIdle: root.option("showWhenIdle", root.settings ? root.settings.cavaShowWhenIdle : true)
                running: root.bar ? !root.bar.barHidden : true
            }
        }
    }

    Component {
        id: idleModule

        IdleWidget {
            state: root.state
        }
    }

    Component {
        id: clipboardModule

        BarButton {
            // fa-clipboard_list. The previous codepoint (f328) resolves to
            // the OpenBSD logo in this Nerd Font build.
            icon: "\ued7b"
            iconSize: 13
            horizontalPadding: 7
            onClicked: root.bar.togglePanel("clipboard", root)
        }
    }

    Component {
        id: emojiModule

        BarButton {
            icon: "\uf118"
            iconSize: 14
            horizontalPadding: 7
            onClicked: {
                root.bar.openPanel = "";
                root.state.emojiOpen = true;
            }
        }
    }

    Component {
        id: weatherModule

        BarButton {
            readonly property var service: root.bar ? root.bar.weather : null

            icon: service && service.current
                  ? service.iconFor(service.current.kind, service.current.isDay)
                  : "\uf0c2"
            label: service ? service.tempText : "--"
            iconSize: 13
            labelSize: Theme.fontSm
            contentSpacing: 5
            horizontalPadding: 7
            onClicked: root.bar.togglePanel("weather", root)
        }
    }

    Component {
        id: batteryModule

        BatteryWidget {
            onOpened: root.bar.togglePanel("battery", root)
        }
    }

    Component {
        id: nightLightModule

        BarButton {
            readonly property var night: root.bar ? root.bar.nightLight : null
            readonly property bool enabled: night ? night.enabled : false

            icon: "\uf186"
            label: enabled ? "ON" : "OFF"
            active: enabled
            accent: Theme.warning
            iconSize: 12
            labelSize: Theme.fontSm
            contentSpacing: 5
            horizontalPadding: 7
            onClicked: if (night) night.setEnabled(!enabled)
        }
    }

    Component {
        id: cpuModule

        BarButton {
            readonly property var stats: root.bar ? root.bar.stats : null
            readonly property int percent: stats ? Math.round(stats.cpuPercent) : 0

            icon: "\uf2db"
            label: root.option("showLabel", true) ? percent + "%" : ""
            active: percent >= 90
            accent: Theme.error
            iconSize: 12
            labelSize: Theme.fontSm
            contentSpacing: 4
            horizontalPadding: 6
            onClicked: root.bar.togglePanel("system", root)
        }
    }

    Component {
        id: ramModule

        BarButton {
            readonly property var stats: root.bar ? root.bar.stats : null
            readonly property int percent: stats ? Math.round(stats.memPercent) : 0

            // fa-memory. f538 has no glyph in the font and painted tofu.
            icon: "\uefc5"
            label: root.option("showLabel", true) ? percent + "%" : ""
            active: percent >= 90
            accent: Theme.error
            iconSize: 12
            labelSize: Theme.fontSm
            contentSpacing: 4
            horizontalPadding: 6
            onClicked: root.bar.togglePanel("system", root)
        }
    }

    Component {
        id: storageModule

        BarButton {
            readonly property var stats: root.bar ? root.bar.stats : null
            readonly property int percent: stats ? Math.round(stats.diskPercent) : 0

            icon: "\uf0a0"
            label: root.option("showLabel", true) ? percent + "%" : ""
            active: percent >= 90
            accent: Theme.error
            iconSize: 12
            labelSize: Theme.fontSm
            contentSpacing: 4
            horizontalPadding: 6
            onClicked: root.bar.togglePanel("system", root)
        }
    }

    Component {
        id: netstatModule

        BarButton {
            readonly property var stats: root.bar ? root.bar.stats : null

            function shortRate(value) {
                var number = Number(value);
                if (!isFinite(number) || number < 1)
                    return "0";
                if (number < 1024)
                    return number.toFixed(0) + "B";
                if (number < 1024 * 1024)
                    return (number / 1024).toFixed(0) + "K";
                if (number < 1024 * 1024 * 1024)
                    return (number / (1024 * 1024)).toFixed(1) + "M";
                return (number / (1024 * 1024 * 1024)).toFixed(1) + "G";
            }

            icon: "\uf0ec"
            label: root.option("showLabel", true) && stats
                   ? "\uf063 " + shortRate(stats.rxRate) + "  \uf062 " + shortRate(stats.txRate)
                   : ""
            iconSize: 11
            labelSize: Theme.fontXs
            contentSpacing: 4
            horizontalPadding: 6
            onClicked: root.bar.togglePanel("system", root)
        }
    }

    Component {
        id: trayModule

        TrayWidget {
            shellWindow: root.bar
            bare: root.settings !== null && root.settings.barFloating
            activeHandle: root.bar ? root.bar.trayHandle : null
            onMenuRequested: function (handle, visual) {
                root.bar.openTrayMenu(handle, visual);
            }
        }
    }

    Component {
        id: updatesModule

        UpdatesWidget {
            settings: root.settings
            hideWhenZero: root.option("hideWhenZero", root.settings
                                       ? root.settings.hideUpdatesWhenZero : true)
            intervalMinutes: root.option("interval", root.settings
                                          ? root.settings.updateIntervalMinutes : 30)
            Component.onCompleted: root.moduleHidden = !visible
            onVisibleChanged: root.moduleHidden = !visible
        }
    }

    Component {
        id: volumeModule

        VolumeWidget {
            onOpened: root.bar.togglePanel("volume", root)
        }
    }

    Component {
        id: networkModule

        NetworkWidget {
            onOpened: root.bar.togglePanel("network", root)
        }
    }

    Component {
        id: bluetoothModule

        BluetoothWidget {
            onOpened: root.bar.togglePanel("bluetooth", root)
        }
    }

    Component {
        id: clockModule

        ClockWidget {
            seconds: root.option("seconds", root.clockSeconds)
            clock24h: root.option("clock24h", root.clockHour24)
            onOpened: root.bar.togglePanel("clock", root)
        }
    }

    Component {
        id: notificationsModule

        NotificationBell {
            state: root.state
            onOpened: root.bar.togglePanel("notifications", root)
        }
    }

    Component {
        id: customModule

        CustomModule {
            definition: root.customDefinition
            settings: root.settings
            media: root.media
        }
    }

    Component {
        id: dividerModule

        Rectangle {
            implicitWidth: 1
            implicitHeight: root.config && root.config.height
                            ? root.config.height : 20
            color: Theme.alpha(Theme.onSurface, 0.10)
        }
    }

    Component {
        id: separatorModule

        Rectangle {
            implicitWidth: 2
            implicitHeight: root.config && root.config.height
                            ? root.config.height : 16
            radius: 1

            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.35; color: Theme.alpha(Theme.onSurface, 0.30) }
                GradientStop { position: 0.65; color: Theme.alpha(Theme.onSurface, 0.30) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    Component {
        id: spaceModule

        Item {
            implicitWidth: root.config && root.config.width
                           ? root.config.width : 12
            implicitHeight: 1
        }
    }
}
