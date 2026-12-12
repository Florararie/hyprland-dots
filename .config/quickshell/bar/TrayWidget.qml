import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../core"

Item {
    id: root

    property var shellWindow
    property var activeHandle: null
    property bool collapsed: false
    // Floating mode already draws a pill behind the module, so the inner tray
    // plate would read as a box inside a box.
    property bool bare: false

    signal menuRequested(var handle, var visual)

    readonly property int itemCount: SystemTray.items.values.length
    visible: itemCount > 0

    implicitWidth: platform.width
    implicitHeight: 30


    // A single platform holds the icons and the collapse button. Collapsing
    // rolls the platform back over the icons instead of hiding loose buttons.
    Rectangle {
        id: platform
        y: 3
        width: root.collapsed ? 18 : iconsRow.width + 20
        height: 24
        radius: 7
        clip: true
        color: collapseTouch.containsMouse || anyIconHover.hovered
               ? Theme.overlay(0.065)
               : root.bare ? "transparent" : Theme.overlay(0.03)

        Behavior on width {
            NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }
        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }

        Row {
            id: iconsRow
            x: 2
            height: parent.height
            spacing: 0
            opacity: root.collapsed ? 0 : 1

            Behavior on opacity {
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            Repeater {
                id: trayRepeater
                model: SystemTray.items

                delegate: Item {
                    id: trayItem
                    required property var modelData

                    function iconSource() {
                        var value = trayItem.modelData.icon;
                        if (!value)
                            return "";
                        if (value.charAt(0) === "/")
                            return "file://" + value;
                        if (value.indexOf("image://") === 0)
                            return value;
                        return Quickshell.iconPath(value, "");
                    }

                    width: 26
                    height: 24
                    clip: true

                    Rectangle {
                        anchors.centerIn: parent
                        width: 24
                        height: 22
                        radius: 6
                        color: root.activeHandle !== null
                               && root.activeHandle === trayItem.modelData.menu
                               ? Theme.alpha(Theme.primary, 0.16)
                               : trayTouch.containsMouse
                                 ? Theme.overlay(0.08)
                                 : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }
                    }

                    Image {
                        id: icon
                        anchors.centerIn: parent
                        width: 15
                        height: 15
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        sourceSize.width: 15
                        sourceSize.height: 15
                        source: trayItem.iconSource()
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: icon.status !== Image.Ready
                        text: "\uf1c5"
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(12)
                    }

                    MouseArea {
                        id: trayTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        z: 2
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: anyIconHover.hovered = true
                        onExited: anyIconHover.hovered = false

                        function showMenu() {
                            if (trayItem.modelData.hasMenu)
                                root.menuRequested(trayItem.modelData.menu, trayItem);
                        }

                        onClicked: function (mouse) {
                            if (mouse.button === Qt.RightButton) {
                                showMenu();
                            } else if (mouse.button === Qt.MiddleButton) {
                                trayItem.modelData.secondaryActivate();
                            } else if (trayItem.modelData.onlyMenu) {
                                showMenu();
                            } else {
                                trayItem.modelData.activate();
                            }
                        }

                        onWheel: function (wheel) {
                            var delta = wheel.angleDelta.y > 0 ? 1 : -1;
                            trayItem.modelData.scroll(delta);
                        }
                    }
                }
            }
        }

        Item {
            id: collapseButton
            anchors.right: parent.right
            width: 18
            height: parent.height

            Text {
                anchors.centerIn: parent
                text: root.collapsed ? "\uf105" : "\uf104"
                color: collapseTouch.containsMouse ? Theme.onSurface : Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
            }

            MouseArea {
                id: collapseTouch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.collapsed = !root.collapsed
            }
        }
    }

    QtObject {
        id: anyIconHover
        property bool hovered: false
    }
}
