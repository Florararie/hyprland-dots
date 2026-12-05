import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

Item {
    id: root

    required property ShellState state
    property MediaController media
    signal launcherRequested()
    signal powerRequested()
    signal settingsRequested()

    implicitWidth: 372
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var sinkAudio: sink && sink.audio ? sink.audio : null
    readonly property var btAdapter: Bluetooth.defaultAdapter
    property string uptime: ""

    readonly property int tileGap: 8
    readonly property real halfTile: (content.width - tileGap) / 2

    function run(command) {
        Quickshell.execDetached(["bash", "-c", command]);
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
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
        }

        Rectangle {
            width: parent.width
            height: 68
            radius: 11
            color: Theme.alpha(Theme.onSurface, 0.03)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.06)

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                Item {
                    width: parent.width
                    height: 18

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "VOLUME"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.sinkAudio
                              ? (root.sinkAudio.muted
                                 ? "muted"
                                 : Math.round(root.sinkAudio.volume * 100) + "%")
                              : "—"
                        color: root.sinkAudio && root.sinkAudio.muted
                               ? Theme.outlineVariant
                               : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Slider {
                    width: parent.width
                    trackHeight: 3
                    knobSize: 10
                    value: root.sinkAudio ? root.sinkAudio.volume : 0
                    to: 1.0
                    interactive: root.sinkAudio !== null
                    onMoved: function (value) {
                        if (root.sinkAudio)
                            root.sinkAudio.volume = value;
                    }
                }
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
