import QtQuick
import Quickshell
import Quickshell.Bluetooth

Item {
    id: root

    implicitWidth: 350
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: {
        if (!adapter)
            return [];

        var list = adapter.devices.values.filter(function (device) {
            return (device.name && device.name !== "")
                   || (device.deviceName && device.deviceName !== "")
                   || device.paired;
        });

        list.sort(function (a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            return (a.name || a.deviceName).localeCompare(b.name || b.deviceName);
        });

        return list.slice(0, 7);
    }

    function deviceLabel(device) {
        return device.name || device.deviceName || device.address;
    }

    function activate(device) {
        if (device.connected)
            device.disconnect();
        else if (device.paired)
            device.connect();
        else
            device.pair();
    }

    Timer {
        id: scanTimer
        interval: 12000
        onTriggered: {
            if (root.adapter)
                root.adapter.discovering = false;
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
        spacing: 10

        PanelHeader {
            width: parent.width
            title: "Bluetooth"
            meta: root.adapter
                  ? (root.adapter.enabled ? "On" : "Off")
                  : "No adapter"
        }

        Item {
            width: parent.width
            height: 30

            Text {
                id: btIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf293"
                color: root.adapter && root.adapter.enabled ? Theme.primary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            Text {
                anchors.left: btIcon.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: root.adapter && root.adapter.name !== ""
                      ? root.adapter.name
                      : "Bluetooth"
                color: Theme.onSurface
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.adapter !== null && root.adapter.enabled
                enabled: root.adapter !== null
                onToggled: function (checked) {
                    if (root.adapter)
                        root.adapter.enabled = checked;
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                text: "DEVICES"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                text: root.adapter && root.adapter.discovering ? "Scanning…" : "Scan"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.adapter !== null
                    onClicked: {
                        if (root.adapter) {
                            root.adapter.discovering = true;
                            scanTimer.restart();
                        }
                    }
                }
            }
        }

        Text {
            visible: root.devices.length === 0
            width: parent.width
            text: root.adapter && root.adapter.enabled
                  ? "No devices in range"
                  : "Bluetooth is disabled"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Repeater {
            model: root.devices

            delegate: Item {
                id: deviceRow
                required property var modelData

                width: content.width
                height: 42

                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: deviceTouch.containsMouse
                           ? Theme.alpha(Theme.onSurface, 0.055)
                           : deviceRow.modelData.connected
                             ? Theme.alpha(Theme.primary, 0.07)
                             : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast }
                    }
                }

                Text {
                    id: deviceIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.deviceLabel(deviceRow.modelData).toLowerCase().indexOf("head") >= 0
                          ? "\uf025"
                          : "\uf293"
                    color: deviceRow.modelData.connected ? Theme.primary : Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }

                Column {
                    anchors.left: deviceIcon.right
                    anchors.leftMargin: 8
                    anchors.right: deviceAction.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: root.deviceLabel(deviceRow.modelData)
                        color: deviceRow.modelData.connected ? Theme.primary : Theme.onSurface
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: deviceRow.modelData.connected
                                      ? Font.DemiBold
                                      : Font.Medium
                    }

                    Text {
                        text: {
                            var device = deviceRow.modelData;
                            if (device.connected)
                                return device.batteryAvailable
                                       ? "Connected · " + Math.round(device.battery * 100) + "%"
                                       : "Connected";
                            if (device.pairing)
                                return "Pairing…";
                            return device.paired ? "Paired" : "Available";
                        }
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Text {
                    id: deviceAction
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: deviceRow.modelData.connected
                          ? "Disconnect"
                          : deviceRow.modelData.paired ? "Connect" : "Pair"
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                MouseArea {
                    id: deviceTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(deviceRow.modelData)
                }
            }
        }
    }
}
