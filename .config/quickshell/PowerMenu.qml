import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: menu

    required property ShellState state
    property SettingsStore settings

    // Keyboard selection. Pointer hover never moves it; clicking an action
    // selects and runs that action.
    property int selected: 0

    readonly property var targetScreen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === focused.name)
                    return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen
    visible: state.powerOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: true
    aboveWindows: true

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-power"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function run(command) {
        menu.state.powerOpen = false;
        Quickshell.execDetached(["bash", "-c", command]);
    }

    function setting(key, fallback) {
        return menu.settings && menu.settings[key] !== ""
               ? menu.settings[key] : fallback;
    }

    function moveSelection(delta) {
        var total = 5;
        selected = (selected + delta + total) % total;
    }

    function activateSelected() {
        var actions = [lockAction, logoutAction, sleepAction,
                       rebootAction, shutdownAction];
        var action = actions[selected];
        if (action)
            action.clicked();
    }

    onVisibleChanged: {
        if (!visible)
            return;
        selected = 0;
        Qt.callLater(function () { keyCatcher.forceActiveFocus(); });
    }

    IpcHandler {
        target: "powermenu"

        function toggle() {
            menu.state.powerOpen = !menu.state.powerOpen;
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: menu.state.powerOpen = false
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_A
                || event.key === Qt.Key_Up || event.key === Qt.Key_W) {
                menu.moveSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D
                       || event.key === Qt.Key_Down || event.key === Qt.Key_S) {
                menu.moveSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                       || event.key === Qt.Key_Space) {
                menu.activateSelected();
                event.accepted = true;
            }
        }
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: menu.settings
        onDismissed: menu.state.powerOpen = false
    }

    Rectangle {
        id: card
        width: 540
        height: cardColumn.implicitHeight + 32
        anchors.centerIn: parent
        radius: 18
        color: Theme.alpha(Theme.background, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.34)

        opacity: menu.visible ? 1 : 0
        scale: menu.visible ? 1 : 0.97
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        Column {
            id: cardColumn
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.left: parent.left
            anchors.leftMargin: 22
            width: parent.width - 44
            spacing: 16

            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SESSION"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Quickshell.env("HOSTNAME") ? Quickshell.env("HOSTNAME") : "Hyprland"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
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
                spacing: 10

                PowerAction {
                    id: lockAction
                    width: (powerRow.width - powerRow.spacing * 4) / 5
                    height: 82
                    iconSize: 23
                    labelSize: Theme.fontSm
                    icon: "\uf023"
                    label: "Lock"
                    accent: Theme.secondary
                    selected: menu.selected === 0
                    onClicked: {
                        menu.selected = 0;
                        menu.run(menu.setting("powerLockCommand",
                                              "loginctl lock-session"));
                    }
                }

                PowerAction {
                    id: logoutAction
                    width: (powerRow.width - powerRow.spacing * 4) / 5
                    height: 82
                    iconSize: 23
                    labelSize: Theme.fontSm
                    icon: "\uf2f5"
                    label: "Logout"
                    accent: Theme.primary
                    selected: menu.selected === 1
                    onClicked: {
                        menu.selected = 1;
                        menu.run(menu.setting("powerLogoutCommand",
                                              "hyprshutdown"));
                    }
                }

                PowerAction {
                    id: sleepAction
                    width: (powerRow.width - powerRow.spacing * 4) / 5
                    height: 82
                    iconSize: 23
                    labelSize: Theme.fontSm
                    icon: "\uf186"
                    label: "Sleep"
                    accent: Theme.tertiary
                    selected: menu.selected === 2
                    onClicked: {
                        menu.selected = 2;
                        menu.run(menu.setting("powerSleepCommand",
                                              "systemctl suspend"));
                    }
                }

                PowerAction {
                    id: rebootAction
                    width: (powerRow.width - powerRow.spacing * 4) / 5
                    height: 82
                    iconSize: 23
                    labelSize: Theme.fontSm
                    icon: "\uf021"
                    label: "Reboot"
                    accent: Theme.warning
                    selected: menu.selected === 3
                    onClicked: {
                        menu.selected = 3;
                        menu.run(menu.setting("powerRebootCommand",
                                              "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'"));
                    }
                }

                PowerAction {
                    id: shutdownAction
                    width: (powerRow.width - powerRow.spacing * 4) / 5
                    height: 82
                    iconSize: 23
                    labelSize: Theme.fontSm
                    icon: "\uf011"
                    label: "Shutdown"
                    accent: Theme.error
                    selected: menu.selected === 4
                    onClicked: {
                        menu.selected = 4;
                        menu.run(menu.setting("powerShutdownCommand",
                                              "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'"));
                    }
                }
            }

            Item {
                width: parent.width
                height: 14

                Text {
                    anchors.left: parent.left
                    text: "Log out of the Hyprland session"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                Text {
                    anchors.right: parent.right
                    text: "ESC"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.letterSpacing: 0.8
                }
            }
        }
    }
}
