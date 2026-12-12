import QtQuick
import "../core"
import "../services"

// Full-window click catcher behind the launcher and menus. The dim itself is
// optional: without it the surface stays fully transparent, so only the card
// is drawn and compositor animation has nothing to sweep across the screen.
Rectangle {
    id: root

    property SettingsStore settings
    property color dimColor: Theme.alpha("#000000", 0.46)

    signal dismissed()

    color: settings && settings.panelBackdrop ? dimColor : "transparent"

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }
}
