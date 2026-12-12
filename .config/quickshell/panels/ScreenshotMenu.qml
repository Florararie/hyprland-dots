import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../core"
import "../services"
import "../bar"
import "../components"

// Optional screenshot menu. Captures with scripts/screenshot.sh after hiding
// this window, so there is no rofi fade to work around and no animation or
// cursor toggling.
PanelWindow {
    id: menu

    required property ShellState state
    property SettingsStore settings

    property int delaySeconds: 0

    // Keyboard selection across two rows: modes on top, delay -/+ below.
    // Pointer hover never moves it; clicking an item selects and acts.
    property int selected: 0
    readonly property int modeCount: 4

    readonly property string scriptPath: Quickshell.shellDir
                                         + "/scripts/screenshot.sh"

    readonly property var captureModes: ["full", "window", "select", "region"]

    // Same directory default as scripts/screenshot.sh, so an IPC capture and a
    // menu capture land side by side.
    readonly property string captureDir: {
        var dir = Quickshell.env("SCREENSHOT_DIR");
        if (dir)
            return dir;
        return (Quickshell.env("HOME") || "") + "/Pictures/Screenshots";
    }

    function timestamp() {
        function pad(value, width) {
            var text = String(value);
            while (text.length < width)
                text = "0" + text;
            return text;
        }
        var now = new Date();
        return now.getFullYear() + "-" + pad(now.getMonth() + 1, 2) + "-"
               + pad(now.getDate(), 2) + "_" + pad(now.getHours(), 2) + "-"
               + pad(now.getMinutes(), 2) + "-" + pad(now.getSeconds(), 2)
               + "-" + pad(now.getMilliseconds(), 3);
    }

    // `shell capture` entry point. Options are validated here so a bad call
    // never flashes a countdown or a failure notification, and the path is
    // returned before the detached script starts, so callers can poll it.
    function requestCapture(mode, format, quality, delay) {
        var cleanMode = String(mode).toLowerCase();
        if (captureModes.indexOf(cleanMode) < 0)
            return "";
        var cleanFormat = String(format).toLowerCase();
        if (cleanFormat === "jpg")
            cleanFormat = "jpeg";
        if (cleanFormat !== "png" && cleanFormat !== "jpeg")
            return "";
        var cleanQuality = Math.round(Number(quality));
        if (!isFinite(cleanQuality))
            cleanQuality = 80;
        cleanQuality = Math.max(1, Math.min(100, cleanQuality));
        var cleanDelay = Math.round(Number(delay));
        if (!isFinite(cleanDelay) || cleanDelay < 0)
            cleanDelay = 0;
        cleanDelay = Math.min(30, cleanDelay);

        var extension = cleanFormat === "jpeg" ? "jpg" : "png";
        var outfile = captureDir + "/screenshot_" + timestamp()
                      + "." + extension;
        menu.state.screenshotOpen = false;
        Quickshell.execDetached(["bash", scriptPath, cleanMode,
                                 String(cleanDelay),
                                 String(Theme.primary).replace("#", ""),
                                 cleanFormat, String(cleanQuality), outfile]);
        return outfile;
    }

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
    visible: state.screenshotOpen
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
    WlrLayershell.namespace: "quickshell-screenshot"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function close() {
        state.screenshotOpen = false;
    }

    // Get out of the way and capture. The menu's namespace has a Hyprland
    // no_anim layer rule, so the window is gone from the composited frame the
    // moment it hides; no sleep or frame counting is needed here. The delay
    // belongs to the countdown notifications afterwards, so the menu is gone
    // and the desktop is yours while the script counts down.
    function capture(mode) {
        menu.state.screenshotOpen = false;
        Quickshell.execDetached(["bash", menu.scriptPath, mode,
                                 String(menu.delaySeconds),
                                 String(Theme.primary).replace("#", "")]);
    }

    function moveSelection(dx, dy) {
        if (dx !== 0) {
            if (selected < modeCount)
                selected = (selected + dx + modeCount) % modeCount;
            else
                selected = modeCount + ((selected - modeCount + dx + 2) % 2);
            return;
        }
        if (selected < modeCount) {
            if (dy > 0)
                selected = modeCount + selected % 2;
        } else if (dy < 0) {
            selected -= modeCount;
        }
    }

    function activateSelected() {
        if (selected === 0)
            capture("full");
        else if (selected === 1)
            capture("window");
        else if (selected === 2)
            capture("select");
        else if (selected === 3)
            capture("region");
        else if (selected === 4)
            delaySeconds = Math.max(0, delaySeconds - 1);
        else if (selected === 5)
            delaySeconds = Math.min(30, delaySeconds + 1);
    }

    onVisibleChanged: {
        if (!visible)
            return;
        selected = 0;
        Qt.callLater(function () { keyCatcher.forceActiveFocus(); });
    }

    IpcHandler {
        target: "screenshot"

        function toggle() {
            menu.state.screenshotOpen = !menu.state.screenshotOpen;
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: menu.close()
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_A) {
                menu.moveSelection(-1, 0);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D) {
                menu.moveSelection(1, 0);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_W) {
                menu.moveSelection(0, -1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_S) {
                menu.moveSelection(0, 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                       || event.key === Qt.Key_Space) {
                menu.activateSelected();
                event.accepted = true;
            }
        }
    }

    // The capture is spawned detached on purpose: a pipe-backed Process stays
    // "running" while any grandchild (wl-copy) holds the descriptor, which
    // silently swallowed every follow-up capture.

    MenuBackdrop {
        anchors.fill: parent
        settings: menu.settings
        onDismissed: menu.close()
    }

    Rectangle {
        id: card
        width: 580
        height: cardColumn.implicitHeight + 36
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
            spacing: 14

            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SCREENSHOT"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "ESC close"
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
                id: modeRow
                width: parent.width
                spacing: 10

                PowerAction {
                    width: (modeRow.width - modeRow.spacing * 3) / 4
                    height: 84
                    iconSize: 22
                    labelSize: Theme.fontSm
                    icon: "\uf108"
                    label: "Full screen"
                    accent: Theme.primary
                    selected: menu.selected === 0
                    onClicked: {
                        menu.selected = 0;
                        menu.capture("full");
                    }
                }

                PowerAction {
                    width: (modeRow.width - modeRow.spacing * 3) / 4
                    height: 84
                    iconSize: 22
                    labelSize: Theme.fontSm
                    icon: "\uf2d0"
                    label: "Window"
                    accent: Theme.secondary
                    selected: menu.selected === 1
                    onClicked: {
                        menu.selected = 1;
                        menu.capture("window");
                    }
                }

                PowerAction {
                    width: (modeRow.width - modeRow.spacing * 3) / 4
                    height: 84
                    iconSize: 22
                    labelSize: Theme.fontSm
                    icon: "\uf245"
                    label: "Select"
                    accent: Theme.tertiary
                    selected: menu.selected === 2
                    onClicked: {
                        menu.selected = 2;
                        menu.capture("select");
                    }
                }

                PowerAction {
                    width: (modeRow.width - modeRow.spacing * 3) / 4
                    height: 84
                    iconSize: 22
                    labelSize: Theme.fontSm
                    icon: "\uf125"
                    label: "Region"
                    accent: Theme.success
                    selected: menu.selected === 3
                    onClicked: {
                        menu.selected = 3;
                        menu.capture("region");
                    }
                }
            }

            Item {
                width: parent.width
                height: 34

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Delay"
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    BarButton {
                        label: "−"
                        labelSize: Theme.fontMd
                        horizontalPadding: 9
                        active: menu.selected === 4
                        onClicked: {
                            menu.selected = 4;
                            menu.delaySeconds = Math.max(0, menu.delaySeconds - 1);
                        }
                    }

                    Text {
                        width: 42
                        anchors.verticalCenter: parent.verticalCenter
                        text: menu.delaySeconds + " s"
                        color: Theme.onSurface
                        horizontalAlignment: Text.AlignHCenter
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                    }

                    BarButton {
                        label: "+"
                        labelSize: Theme.fontMd
                        horizontalPadding: 9
                        active: menu.selected === 5
                        onClicked: {
                            menu.selected = 5;
                            menu.delaySeconds = Math.min(30, menu.delaySeconds + 1);
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: menu.delaySeconds > 0 ? 34 : 16

                Text {
                    anchors.left: parent.left
                    width: parent.width
                    text: menu.delaySeconds > 0
                          ? "Menu closes, then a " + menu.delaySeconds
                            + " second countdown runs before the capture. Saved to "
                            + "~/Pictures/Screenshots and copied to the clipboard"
                          : "Saved to ~/Pictures/Screenshots and copied to the clipboard"
                    color: Theme.outlineVariant
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }
    }
}
