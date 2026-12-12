import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../core"
import "../services"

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

    // Hyprland flags individual windows as urgent when they request attention
    // (which is how a file opened into an app on another workspace announces
    // itself). Pulse that workspace until the window actually gets focus, the
    // same way wayle's urgent workspace indicator does.
    readonly property bool blink: blinkTimer.blinkOn
    readonly property bool anyUrgent: {
        var list = Hyprland.toplevels.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].urgent && list[i].workspace && list[i].workspace.id > 0)
                return true;
        }
        return false;
    }

    function urgentCount(id) {
        var list = Hyprland.toplevels.values;
        var count = 0;
        for (var i = 0; i < list.length; i++) {
            var toplevel = list[i];
            if (toplevel.urgent && toplevel.workspace
                && toplevel.workspace.id === id)
                count++;
        }
        return count;
    }

    Timer {
        id: blinkTimer
        interval: 500 // wayle's BLINK_INTERVAL
        repeat: true
        running: root.anyUrgent
        property bool blinkOn: false

        onRunningChanged: {
            if (!running)
                blinkOn = false;
        }
        onTriggered: blinkOn = !blinkOn
    }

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
            readonly property bool urgent: !isActive
                && ws && ws.id > 0
                && root.urgentCount(ws.id) > 0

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
                         ? Theme.overlay(0.07)
                         : "transparent"
                border.width: wsItem.isActive || wsItem.urgent ? 1 : 0
                border.color: wsItem.urgent
                              ? Theme.alpha(Theme.warning, 0.45)
                              : Theme.alpha(Theme.primary, 0.35)

                Behavior on color {
                    ColorAnimation { duration: Theme.animFast }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.warning
                    opacity: wsItem.urgent ? (root.blink ? 0.22 : 0.03) : 0

                    Behavior on opacity {
                        NumberAnimation { duration: Theme.animFast }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                text: wsItem.ws ? wsItem.ws.name : ""
                color: wsItem.isActive
                       ? Theme.primary
                       : wsItem.urgent
                         ? Theme.warning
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
