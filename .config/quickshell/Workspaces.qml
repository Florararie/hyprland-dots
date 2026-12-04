import QtQuick
import Quickshell
import Quickshell.Hyprland

Row {
    id: root

    required property var shellScreen
    property SettingsStore settings
    property HyprlandBridge bridge

    spacing: 3
    height: 30

    // Referencing the model keeps the monitor lookup live across IPC updates.
    readonly property var monitor: {
        var monitors = Hyprland.monitors.values;
        for (var i = 0; i < monitors.length; i++) {
            if (monitors[i].name === root.shellScreen.name)
                return monitors[i];
        }
        return null;
    }
    readonly property int activeId: monitor && monitor.activeWorkspace
                                    ? monitor.activeWorkspace.id
                                    : -1

    function switchTo(id) {
        if (root.bridge)
            root.bridge.workspace(id);
        else
            Hyprland.dispatch("workspace " + id);
    }

    function switchRelative(delta) {
        if (root.bridge)
            root.bridge.workspaceRelative(delta);
        else
            Hyprland.dispatch("workspace " + (delta > 0 ? "e+1" : "e-1"));
    }

    Repeater {
        model: Hyprland.workspaces

        delegate: Item {
            id: wsItem
            required property var modelData

            readonly property var ws: modelData
            readonly property bool onThisScreen: ws
                && ws.id > 0
                && ws.monitor !== null
                && ws.monitor.name === root.shellScreen.name
            readonly property bool isActive: ws && ws.id === root.activeId
            readonly property bool occupied: ws
                && ws.lastIpcObject
                && ws.lastIpcObject["windows"] > 0

            visible: onThisScreen
            width: 28
            height: 30

            Rectangle {
                anchors.centerIn: parent
                width: 28
                height: 27
                radius: 7
                color: wsItem.isActive
                       ? Theme.alpha(Theme.primary, 0.16)
                       : wsTouch.containsMouse
                         ? Theme.alpha(Theme.onSurface, 0.07)
                         : "transparent"
                border.width: wsItem.isActive ? 1 : 0
                border.color: Theme.alpha(Theme.primary, 0.35)

                Behavior on color {
                    ColorAnimation { duration: Theme.animFast }
                }
            }

            Text {
                anchors.centerIn: parent
                text: wsItem.ws ? wsItem.ws.name : ""
                color: wsItem.isActive
                       ? Theme.primary
                       : wsItem.occupied ? Theme.onSurface : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: wsItem.isActive ? Font.DemiBold : Font.Medium
            }

            Rectangle {
                visible: wsItem.isActive
                width: 12
                height: 2
                radius: 1
                color: Theme.primary
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                anchors.horizontalCenter: parent.horizontalCenter
            }

            MouseArea {
                id: wsTouch
                anchors.fill: parent
                hoverEnabled: true
                z: 2
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton
                onClicked: root.switchTo(wsItem.ws.id)
                onWheel: function (wheel) {
                    if (root.settings && !root.settings.workspaceScroll)
                        return;
                    root.switchRelative(wheel.angleDelta.y > 0 ? -1 : 1);
                }
            }
        }
    }
}
