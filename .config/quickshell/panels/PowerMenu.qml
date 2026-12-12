import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../core/Actions.js" as Actions
import "../core"
import "../services"
import "../components"

PanelWindow {
    id: menu

    required property ShellState state
    property SettingsStore settings

    // Keyboard selection. Pointer hover never moves it; clicking an action
    // selects and runs that action.
    property int selected: 0
    // Set when the chosen action needs confirmation before it runs.
    property var confirmAction: null

    readonly property var actions: Actions.powerList(menu.settings
                                                     ? menu.settings.powerCustomActions
                                                     : "")
    readonly property var customActions: Actions.customActions(menu.settings
                                                               ? menu.settings.powerCustomActions
                                                               : "")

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

    function accentFor(name) {
        return Theme[name] !== undefined ? Theme[name] : Theme.primary;
    }

    // Destructive actions ask first; `shell action <name>` and keybinds stay
    // immediate because they never pass through this menu.
    function choose(action) {
        if (!action)
            return;
        if (action.confirm && (!menu.settings || menu.settings.powerConfirmActions)) {
            confirmAction = action;
            return;
        }
        menu.runAction(action);
    }

    function runAction(action) {
        if (!action)
            return;
        menu.state.powerOpen = false;
        confirmAction = null;
        Quickshell.execDetached(["bash", "-c",
            Actions.fullCommand(action, menu.settings)]);
    }

    function moveSelection(delta) {
        var total = menu.actions.length;
        if (total === 0)
            return;
        selected = (selected + delta + total) % total;
    }

    function activateSelected() {
        if (menu.confirmAction !== null) {
            menu.runAction(menu.confirmAction);
            return;
        }
        if (menu.selected >= 0 && menu.selected < menu.actions.length)
            menu.choose(menu.actions[menu.selected]);
    }

    onVisibleChanged: {
        if (!visible)
            return;
        selected = 0;
        confirmAction = null;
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

        Keys.onEscapePressed: {
            if (menu.confirmAction !== null)
                menu.confirmAction = null;
            else
                menu.state.powerOpen = false;
        }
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

                Repeater {
                    id: actionList
                    model: Actions.powerActions

                    delegate: PowerAction {
                        id: actionButton
                        required property var modelData
                        required property int index

                        width: (powerRow.width - powerRow.spacing
                                * (Actions.powerActions.length - 1))
                               / Actions.powerActions.length
                        height: 82
                        iconSize: 23
                        labelSize: Theme.fontSm
                        icon: modelData.icon
                        label: modelData.label
                        accent: menu.accentFor(modelData.accent)
                        selected: menu.selected === index
                        onClicked: {
                            menu.selected = index;
                            menu.choose(modelData);
                        }
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 10
                visible: menu.customActions.length > 0

                Repeater {
                    model: menu.customActions

                    delegate: PowerAction {
                        required property var modelData
                        required property int index

                        readonly property int fixedCount: Actions.powerActions.length

                        width: (powerRow.width - powerRow.spacing * 4) / 5
                        height: 62
                        iconSize: 18
                        labelSize: Theme.fontXs
                        icon: modelData.icon
                        label: modelData.label
                        accent: menu.accentFor(modelData.accent)
                        selected: menu.selected === fixedCount + index
                        onClicked: {
                            menu.selected = fixedCount + index;
                            menu.choose(modelData);
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 16

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: menu.confirmAction !== null
                          ? "Confirm " + menu.confirmAction.label + "?"
                          : "Log out of the Hyprland session"
                    color: menu.confirmAction !== null
                           ? Theme.warning : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    visible: menu.confirmAction !== null

                    Text {
                        text: "Cancel"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: menu.confirmAction = null
                        }
                    }

                    Text {
                        text: "Confirm"
                        color: Theme.error
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -5
                            cursorShape: Qt.PointingHandCursor
                            onClicked: menu.runAction(menu.confirmAction)
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: menu.confirmAction === null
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
