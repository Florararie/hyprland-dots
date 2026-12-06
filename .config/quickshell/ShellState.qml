import QtQuick

QtObject {
    // Do Not Disturb suppresses toast popups (notifications are still tracked).
    property bool dnd: false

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
