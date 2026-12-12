import QtQuick

QtObject {
    id: root

    // Do Not Disturb suppresses toast popups (notifications are still tracked).
    property bool dnd: false

    // Timed Do Not Disturb. dndUntil is a Date.now() timestamp and
    // dndScheduled stays true until the timer below clears it, so bindings do
    // not have to re-read the clock.
    property double dndUntil: 0
    property bool dndScheduled: false
    readonly property bool dndActive: dnd || dndScheduled

    function dndFor(minutes) {
        if (!(minutes > 0))
            return;
        root.dnd = false;
        root.dndUntil = Date.now() + minutes * 60000;
        root.dndScheduled = true;
    }

    function dndUntilLabel() {
        if (!root.dndScheduled)
            return "";
        return Qt.formatTime(new Date(root.dndUntil), "hh:mm");
    }

    function clearDnd() {
        root.dnd = false;
        root.dndUntil = 0;
        root.dndScheduled = false;
    }

    // Single toggle used by every DND button so the panel switch, the
    // dashboard tile and IPC always agree on what "toggle" means.
    function toggleDnd() {
        if (root.dndActive)
            root.clearDnd();
        else
            root.dnd = true;
    }

    // Mirrors the IdleInhibitor held by the bar.
    property bool idleInhibit: false

    // Number of notifications received since the panel was last opened.
    property int unread: 0

    // Which popout is open on the focused bar ("" when none).
    property string openPanel: ""

    // Full-screen overlays owned by shell.qml.
    property bool launcherOpen: false
    property bool powerOpen: false
    property bool settingsOpen: false
    property bool wallpaperOpen: false
    property bool screenshotOpen: false
    property bool emojiOpen: false

    // Scripting hook: `quickshell ipc call shell panel <name>`.
    signal panelRequested(string name)
}
