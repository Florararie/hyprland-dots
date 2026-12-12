import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import "../core/Actions.js" as Actions
import "../core"
import "../services"
import "../bar"
import "../components"

Item {
    id: root

    required property ShellState state
    property SettingsStore settings
    property MediaController media
    property var weather: null
    property var stats: null
    property var nightLight: null

    signal launcherRequested()
    signal settingsRequested()
    signal weatherRequested()
    signal systemRequested()

    implicitWidth: 372
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property var btAdapter: Bluetooth.defaultAdapter
    property string uptime: ""

    readonly property int tileGap: 8
    readonly property real halfTile: (content.width - tileGap) / 2

    readonly property bool weatherReady: root.weather !== null
                                         && root.weather.configured
                                         && root.weather.ready

    // Power profiles --------------------------------------------------
    // PowerProfiles is a live singleton, so the tile always shows whatever
    // profile the system is currently on, including changes made elsewhere.
    readonly property bool profilesAvailable: typeof PowerProfiles.profile === "number"
    readonly property int powerProfile: root.profilesAvailable
                                        ? PowerProfiles.profile
                                        : PowerProfile.Balanced
    readonly property string powerProfileLabel: {
        if (!root.profilesAvailable)
            return "Unavailable";
        if (root.powerProfile === PowerProfile.PowerSaver)
            return "Power Saver";
        if (root.powerProfile === PowerProfile.Performance)
            return "Performance";
        return "Balanced";
    }
    readonly property string powerProfileIcon: {
        if (root.powerProfile === PowerProfile.PowerSaver)
            return "\uf06c";
        if (root.powerProfile === PowerProfile.Performance)
            return "\uf0e7";
        return "\uf24e";
    }
    readonly property color powerProfileAccent: {
        if (root.powerProfile === PowerProfile.PowerSaver)
            return Theme.success;
        if (root.powerProfile === PowerProfile.Performance)
            return Theme.warning;
        return Theme.primary;
    }

    // Saver -> Balanced -> Performance, wrapping back to Saver.
    function cyclePowerProfile() {
        if (!root.profilesAvailable)
            return;
        if (root.powerProfile === PowerProfile.PowerSaver)
            PowerProfiles.profile = PowerProfile.Balanced;
        else if (root.powerProfile === PowerProfile.Balanced)
            PowerProfiles.profile = PowerProfile.Performance;
        else
            PowerProfiles.profile = PowerProfile.PowerSaver;
    }

    function run(command) {
        Quickshell.execDetached(["bash", "-c", command]);
    }

    function accentFor(name) {
        return Theme[name] !== undefined ? Theme[name] : Theme.primary;
    }

    // Session buttons share Actions.powerActions with the power menu and
    // `shell action <name>`, so a command edited in settings and the
    // before/after hooks reach every entry point. Confirmation stays in the
    // power menu; these are quick actions.
    function runAction(action) {
        if (action)
            root.run(Actions.fullCommand(action, root.settings));
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: uptimeProcess.running = true
    }

    Process {
        id: uptimeProcess
        command: ["bash", "-c", "uptime -p 2>/dev/null | sed 's/^up //'"]
        stdout: StdioCollector {
            onStreamFinished: root.uptime = text.trim()
        }
    }

    PanelBackground {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 14

        Item {
            width: parent.width
            height: 20

            PanelHeader {
                width: parent.width - 28
                title: "Dashboard"
                meta: root.uptime !== "" ? "up " + root.uptime : ""
            }

            BarButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "\uf013"
                iconSize: 12
                horizontalPadding: 6
                onClicked: root.settingsRequested()
            }
        }

        DashboardProfile { }

        DashboardNowPlaying {
            media: root.media
        }

        Rectangle {
            width: parent.width
            height: 36
            radius: 10
            color: searchTouch.containsMouse
                   ? Theme.alpha(Theme.secondary, 0.16)
                   : Theme.alpha(Theme.secondary, 0.08)
            border.width: 1
            border.color: Theme.alpha(Theme.secondary, 0.22)

            Text {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf002"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
            }

            Text {
                anchors.left: searchIcon.right
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                text: "Search applications"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
            }

            MouseArea {
                id: searchTouch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launcherRequested()
            }
        }

        Grid {
            width: parent.width
            columns: 2
            columnSpacing: root.tileGap
            rowSpacing: root.tileGap

            QuickTile {
                width: root.halfTile
                height: 52
                icon: "\uf1eb"
                label: "Wi-Fi"
                status: Networking.wifiEnabled ? "On" : "Off"
                active: Networking.wifiEnabled
                accent: Theme.primary
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }

            QuickTile {
                width: root.halfTile
                height: 52
                icon: "\uf293"
                label: "Bluetooth"
                status: root.btAdapter && root.btAdapter.enabled ? "On" : "Off"
                active: root.btAdapter !== null && root.btAdapter.enabled
                accent: Theme.tertiary
                onClicked: {
                    if (root.btAdapter)
                        root.btAdapter.enabled = !root.btAdapter.enabled;
                }
            }

            QuickTile {
                width: root.halfTile
                height: 52
                icon: "\uf1f6"
                label: "Do not disturb"
                status: root.state.dndActive ? "On" : "Off"
                active: root.state.dndActive
                accent: Theme.warning
                onClicked: root.state.toggleDnd()
            }

            QuickTile {
                width: root.halfTile
                height: 52
                icon: "\uf254"
                label: "Idle inhibit"
                status: root.state.idleInhibit ? "On" : "Off"
                active: root.state.idleInhibit
                accent: Theme.secondary
                onClicked: root.state.idleInhibit = !root.state.idleInhibit
            }

            QuickTile {
                width: root.halfTile
                height: 52
                icon: "\uf186"
                label: "Night light"
                status: root.nightLight && root.nightLight.enabled ? "On" : "Off"
                active: root.nightLight !== null && root.nightLight.enabled
                accent: Theme.warning
                onClicked: {
                    if (root.nightLight)
                        root.nightLight.setEnabled(!root.nightLight.enabled);
                }
            }

            QuickTile {
                width: root.halfTile
                height: 52
                icon: root.powerProfileIcon
                label: "Power profile"
                status: root.powerProfileLabel
                active: root.profilesAvailable
                        && root.powerProfile !== PowerProfile.Balanced
                accent: root.powerProfileAccent
                onClicked: root.cyclePowerProfile()
            }
        }

        DashboardWeather {
            weather: root.weather
            weatherReady: root.weatherReady
            onOpenRequested: root.weatherRequested()
        }
        DashboardSystem {
            stats: root.stats
            onOpenRequested: root.systemRequested()
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Row {
            id: powerRow
            width: parent.width
            spacing: 6

            Repeater {
                model: Actions.powerActions

                delegate: PowerAction {
                    required property var modelData

                    width: (powerRow.width - powerRow.spacing
                            * (Actions.powerActions.length - 1))
                           / Actions.powerActions.length
                    height: 56
                    iconSize: 16
                    icon: modelData.icon
                    label: modelData.label
                    accent: root.accentFor(modelData.accent)
                    onClicked: root.runAction(modelData)
                }
            }
        }
    }
}
