import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.UPower

Item {
    id: root

    required property ShellState state
    property MediaController media
    property var weather: null
    property var stats: null
    property var nightLight: null

    signal launcherRequested()
    signal powerRequested()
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

    function statLabel(index) {
        return index === 0 ? "CPU" : index === 1 ? "MEMORY" : "DISK";
    }

    function statValue(index) {
        if (!root.stats)
            return "—";
        if (index === 0)
            return Math.round(root.stats.cpuPercent) + "%";
        if (index === 1)
            return root.stats.formatBytes(root.stats.memUsedKb * 1024)
                   + " / " + root.stats.formatBytes(root.stats.memTotalKb * 1024);
        return root.stats.diskTotalBytes > 0
               ? Math.round(root.stats.diskPercent) + "%  ·  "
                 + root.stats.formatBytes(root.stats.diskUsedBytes)
               : "—";
    }

    function statFraction(index) {
        if (!root.stats)
            return 0;
        if (index === 0)
            return root.stats.cpuPercent / 100;
        if (index === 1)
            return root.stats.memPercent / 100;
        return root.stats.diskPercent / 100;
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

        Item {
            width: parent.width
            height: 54

            ClippingRectangle {
                id: avatar
                width: 52
                height: 52
                radius: 14
                color: Theme.alpha(Theme.secondary, 0.22)
                border.width: 1
                border.color: Theme.alpha(Theme.primary, 0.35)

                Image {
                    id: avatarImage
                    readonly property string faceSource: "file://"
                            + Quickshell.env("HOME") + "/.face"
                    readonly property string configSource: "file://"
                            + Quickshell.env("HOME")
                            + "/.config/hypr/images/profile.png"
                    property string chosenSource: faceSource
                    anchors.fill: parent
                    source: chosenSource
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 104
                    sourceSize.height: 104
                    asynchronous: true
                    // The face file can change while the shell is running.
                    cache: false

                    // Fall back from ~/.face to the old profile.png and, if
                    // neither loads, the glyph below stays visible.
                    onStatusChanged: {
                        if (status === Image.Error && chosenSource === faceSource)
                            chosenSource = configSource;
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: avatarImage.status !== Image.Ready
                    text: "\uf007"
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 20
                }
            }

            Column {
                anchors.left: avatar.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: Quickshell.env("USER") ? Quickshell.env("USER") : "user"
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                }

                Text {
                    width: parent.width
                    text: (Quickshell.env("HOSTNAME") ? Quickshell.env("HOSTNAME") : "CachyOS")
                          + " · Hyprland"
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }

        // Compact now-playing card --------------------------------------
        Rectangle {
            width: parent.width
            height: 62
            radius: 11
            color: Theme.alpha(Theme.onSurface, 0.03)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.06)

            ClippingRectangle {
                id: miniArt
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 42
                height: 42
                radius: 8
                color: Theme.alpha(Theme.secondary, 0.18)

                Text {
                    anchors.centerIn: parent
                    visible: miniImage.status !== Image.Ready
                    text: "\uf001"
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                }

                Image {
                    id: miniImage
                    anchors.fill: parent
                    visible: source !== "" && status === Image.Ready
                    source: root.media ? root.media.artUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                }
            }

            Column {
                anchors.left: miniArt.right
                anchors.leftMargin: 10
                anchors.right: miniControls.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: root.media && root.media.title !== ""
                          ? root.media.title
                          : "Nothing playing"
                    color: root.media && root.media.hasPlayer ? Theme.onSurface : Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    text: root.media && root.media.artist !== ""
                          ? root.media.artist
                          : root.media && root.media.hasPlayer
                            ? root.media.identity
                            : "Start something in your player"
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            Row {
                id: miniControls
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Text {
                    visible: root.media !== null && root.media.multiple
                    text: "\uf079"
                    color: Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 11

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.media) root.media.cycle(1)
                    }
                }

                Text {
                    text: "\uf04a"
                    color: root.media && root.media.player
                           && root.media.player.canGoPrevious
                           ? Theme.onSurfaceVariant : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 11

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.media) root.media.previous()
                    }
                }

                Text {
                    text: root.media && root.media.player
                          && root.media.player.isPlaying
                          ? "\uf04c" : "\uf04b"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.media) root.media.toggle()
                    }
                }

                Text {
                    text: "\uf04e"
                    color: root.media && root.media.player
                           && root.media.player.canGoNext
                           ? Theme.onSurfaceVariant : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 11

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.media) root.media.next()
                    }
                }
            }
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
                font.pixelSize: 12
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
                status: root.state.dnd ? "On" : "Off"
                active: root.state.dnd
                accent: Theme.warning
                onClicked: root.state.dnd = !root.state.dnd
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

        // Weather overview -----------------------------------------------
        Rectangle {
            width: parent.width
            // Sized from the content plus a roomier bottom inset so the
            // Today/Tomorrow row never sits on the card edge.
            height: weatherContent.implicitHeight + 28
            radius: 11
            visible: root.weather !== null && root.weather.configured
            color: weatherTouch.containsMouse
                   ? Theme.alpha(Theme.tertiary, 0.07)
                   : Theme.alpha(Theme.onSurface, 0.03)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.06)

            Column {
                id: weatherContent
                anchors.top: parent.top
                anchors.topMargin: 12
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                spacing: 4

                Item {
                    width: parent.width
                    height: 13

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "WEATHER"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.weather && root.weather.location !== ""
                              ? root.weather.location
                                + (root.weather.lastUpdated !== ""
                                   ? " · " + root.weather.lastUpdated : "")
                              : root.weather ? root.weather.city : ""
                        color: Theme.outlineVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Item {
                    width: parent.width
                    height: 44

                    Text {
                        id: dashWeatherIcon
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.weather && root.weather.current
                              ? root.weather.iconFor(root.weather.current.kind,
                                                     root.weather.current.isDay)
                              : "\ue312"
                        color: Theme.tertiary
                        font.family: Theme.fontFamily
                        font.pixelSize: 26
                    }

                    Text {
                        id: dashWeatherTemp
                        anchors.left: dashWeatherIcon.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.weather ? root.weather.tempText : "--"
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                    }

                    Column {
                        anchors.left: dashWeatherTemp.right
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: !root.weatherReady
                                  ? (root.weather && root.weather.status === "loading"
                                     ? "Fetching forecast…"
                                     : root.weather && root.weather.status === "error"
                                       ? root.weather.errorText : "No data yet")
                                  : root.weather.labelFor(root.weather.current.kind)
                            color: Theme.onSurface
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                            font.weight: Font.Medium
                        }

                        Text {
                            width: parent.width
                            visible: root.weatherReady
                            text: root.weatherReady
                                  ? "Feels like " + Math.round(root.weather.current.feels)
                                    + (root.weather.units === "fahrenheit" ? "°F" : "°C")
                                    + "  ·  " + Math.round(root.weather.current.humidity) + "%"
                                  : ""
                            color: Theme.outlineVariant
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }
                }

                Row {
                    width: parent.width
                    spacing: 16
                    visible: root.weatherReady

                    Repeater {
                        model: root.weatherReady ? root.weather.days.slice(0, 2) : []

                        delegate: Text {
                            required property var modelData
                            text: modelData.label + "  " + Math.round(modelData.max)
                                  + "° / " + Math.round(modelData.min) + "°"
                            color: Theme.onSurfaceVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }
                }
            }

            MouseArea {
                id: weatherTouch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.weatherRequested()
            }
        }

        // System stats ----------------------------------------------------
        Rectangle {
            width: parent.width
            height: 124
            radius: 11
            visible: root.stats !== null
            color: statsTouch.containsMouse
                   ? Theme.alpha(Theme.secondary, 0.055)
                   : Theme.alpha(Theme.onSurface, 0.03)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.06)

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Item {
                    width: parent.width
                    height: 13

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "SYSTEM"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.stats && root.stats.sampled
                              ? "\uf063 " + root.shortRate(root.stats.rxRate)
                                + "  \uf062 " + root.shortRate(root.stats.txRate)
                              : ""
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Repeater {
                    model: 3

                    delegate: Column {
                        id: mini
                        required property int index
                        width: parent.width
                        spacing: 4

                        Item {
                            width: parent.width
                            height: 13

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.statLabel(mini.index)
                                color: Theme.onSurfaceVariant
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.8
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.statValue(mini.index)
                                color: Theme.onSurface
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                font.weight: Font.Medium
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 4
                            radius: 2
                            color: Theme.alpha(Theme.onSurface, 0.08)

                            Rectangle {
                                width: Math.max(0, Math.min(1, root.statFraction(mini.index)))
                                       * parent.width
                                height: parent.height
                                radius: parent.radius
                                color: root.statFraction(mini.index) >= 0.9 ? Theme.error
                                       : root.statFraction(mini.index) >= 0.7 ? Theme.warning
                                       : Theme.primary

                                Behavior on width {
                                    NumberAnimation {
                                        duration: Theme.animNormal
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: statsTouch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.systemRequested()
            }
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

            PowerAction {
                width: (powerRow.width - powerRow.spacing * 4) / 5
                height: 56
                iconSize: 16
                icon: "\uf023"
                label: "Lock"
                accent: Theme.secondary
                onClicked: root.run("loginctl lock-session")
            }

            PowerAction {
                width: (powerRow.width - powerRow.spacing * 4) / 5
                height: 56
                iconSize: 16
                icon: "\uf2f5"
                label: "Logout"
                accent: Theme.primary
                onClicked: root.run("hyprshutdown")
            }

            PowerAction {
                width: (powerRow.width - powerRow.spacing * 4) / 5
                height: 56
                iconSize: 16
                icon: "\uf186"
                label: "Sleep"
                accent: Theme.tertiary
                onClicked: root.run("systemctl suspend")
            }

            PowerAction {
                width: (powerRow.width - powerRow.spacing * 4) / 5
                height: 56
                iconSize: 16
                icon: "\uf021"
                label: "Reboot"
                accent: Theme.warning
                onClicked: root.run("hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'")
            }

            PowerAction {
                width: (powerRow.width - powerRow.spacing * 4) / 5
                height: 56
                iconSize: 16
                icon: "\uf011"
                label: "Shutdown"
                accent: Theme.error
                onClicked: root.run("hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'")
            }
        }
    }
}
