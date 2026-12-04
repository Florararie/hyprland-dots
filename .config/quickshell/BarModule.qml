import QtQuick
import Quickshell
import "BarLayout.js" as BarLayout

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
    readonly property int extraGap: config && config.gap ? config.gap : 0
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
            color: bare ? "transparent" : Theme.alpha(Theme.onSurface, 0.022)
            border.width: bare ? 0 : 1
            border.color: Theme.alpha(Theme.onSurface, 0.045)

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
