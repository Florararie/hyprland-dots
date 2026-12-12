import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../core"
import "../components"

Item {
    id: root

    implicitWidth: 380
    // A scan can surface dozens of devices; cap the popup and let the list
    // scroll instead of letting it run past the bottom of the screen.
    implicitHeight: Math.min(content.implicitHeight + Theme.panelPadding * 2, 620)

    property bool active: false
    property string notice: ""
    property bool scanOwned: false

    readonly property var adapter: Bluetooth.defaultAdapter

    // Snapshots, not live QObjects: BlueZ removes devices when the adapter is
    // cycled or a scan ends, and a Repeater holding those objects can crash.
    readonly property var deviceSnapshots: {
        if (!adapter)
            return [];

        var list = adapter.devices.values;
        var best = {};

        for (var i = 0; i < list.length; i++) {
            var device = list[i];
            if (!device || device.address === "")
                continue;
            var name = device.name || device.deviceName || "";
            if (name === "" && !device.paired && !device.connected)
                continue;

            best[device.address] = {
                "address": device.address,
                "name": name,
                "icon": device.icon,
                "connected": device.connected,
                "paired": device.paired,
                "pairing": device.pairing,
                "connecting": device.state === BluetoothDeviceState.Connecting,
                "trusted": device.trusted,
                "batteryAvailable": device.batteryAvailable,
                "battery": device.battery
            };
        }

        var ordered = [];
        for (var key in best)
            ordered.push(best[key]);

        ordered.sort(function (a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.paired !== b.paired)
                return a.paired ? -1 : 1;
            return root.deviceLabel(a).localeCompare(root.deviceLabel(b));
        });

        return ordered;
    }

    readonly property var connectedDevices: deviceSnapshots.filter(function (device) {
        return device.connected;
    })

    readonly property var pairedDevices: deviceSnapshots.filter(function (device) {
        return device.paired && !device.connected;
    })

    readonly property var availableDevices: deviceSnapshots.filter(function (device) {
        return !device.paired && !device.connected;
    })

    function deviceLabel(device) {
        if (!device)
            return "";
        return device.name !== "" ? device.name : device.address;
    }

    function iconFor(icon) {
        switch (icon) {
        case "audio-headphones":
        case "audio-headset":
            return "\uf025";
        case "input-keyboard":
        case "input-mouse":
            return "\uf11c";
        case "phone":
            return "\uf10b";
        case "computer":
            return "\uf108";
        case "audio-speakers":
        case "audio-card":
            return "\uf028";
        case "watch":
            return "\uf017";
        default:
            return "\uf293";
        }
    }

    function actionText(device) {
        if (device.pairing || device.connecting)
            return "Cancel";
        if (device.connected)
            return "Disconnect";
        return device.paired ? "Reconnect" : "Pair";
    }

    function liveDevice(address) {
        if (!adapter)
            return null;
        var list = adapter.devices.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].address === address)
                return list[i];
        }
        return null;
    }

    function activate(device) {
        var live = liveDevice(device.address);
        if (!live) {
            showNotice(deviceLabel(device) + " is no longer available", true);
            return;
        }
        if (live.pairing)
            live.cancelPair();
        else if (live.state === BluetoothDeviceState.Connecting)
            live.disconnect();
        else if (live.connected)
            live.disconnect();
        else if (live.paired)
            live.connect();
        else
            live.pair();
    }

    function toggleTrust(device) {
        var live = liveDevice(device.address);
        if (!live) {
            showNotice(deviceLabel(device) + " is no longer available", true);
            return;
        }
        live.trusted = !live.trusted;
        showNotice((live.trusted ? "Trusted " : "Untrusted ")
                   + deviceLabel(device), false);
    }

    function forgetDevice(device) {
        var live = liveDevice(device.address);
        if (!live) {
            showNotice(deviceLabel(device) + " is no longer available", true);
            return;
        }
        live.forget();
        showNotice("Forgot " + deviceLabel(device), false);
    }

    function showNotice(message, isError) {
        root.notice = message;
        root.noticeIsError = isError;
        noticeTimer.restart();
    }

    function stopScan() {
        if (root.adapter && root.scanOwned)
            root.adapter.discovering = false;
        root.scanOwned = false;
        scanTimer.stop();
    }

    property bool noticeIsError: false

    onActiveChanged: {
        if (!active) {
            stopScan();
            notice = "";
        }
    }

    onAdapterChanged: {
        if (!adapter) {
            scanOwned = false;
            scanTimer.stop();
        }
    }

    Timer {
        id: scanTimer
        interval: 15000
        onTriggered: root.stopScan()
    }

    Timer {
        id: noticeTimer
        interval: 5000
        onTriggered: root.notice = ""
    }

    PanelBackground {
        anchors.fill: parent
    }

    Flickable {
        id: scroller
        anchors.fill: parent
        anchors.margins: Theme.panelPadding
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

    Column {
        id: content
        width: scroller.width
        spacing: 9

        PanelHeader {
            width: parent.width
            title: "Bluetooth"
            meta: root.adapter
                  ? (root.adapter.enabled ? "On · " + root.deviceSnapshots.length + " devices" : "Off")
                  : "No adapter"
        }

        // ---------------------------------------------------------------
        // Adapter
        // ---------------------------------------------------------------
        Item {
            width: parent.width
            height: 32

            Text {
                id: adapterIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf293"
                color: root.adapter && root.adapter.enabled ? Theme.primary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(16)
            }

            Column {
                anchors.left: adapterIcon.right
                anchors.leftMargin: 9
                anchors.right: adapterToggle.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: root.adapter && root.adapter.name !== "" ? root.adapter.name : "Bluetooth"
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    text: !root.adapter
                          ? "No adapter found"
                          : root.adapter.enabled ? "Powered on" : "Powered off"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            Toggle {
                id: adapterToggle
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.adapter !== null && root.adapter.enabled
                enabled: root.adapter !== null
                accessibleName: "Bluetooth"
                onToggled: function (checked) {
                    if (root.adapter)
                        root.adapter.enabled = checked;
                }
            }
        }

        Item {
            width: parent.width
            height: 24
            visible: root.adapter !== null && root.adapter.enabled

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Discoverable"
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.adapter !== null && root.adapter.discoverable
                accessibleName: "Discoverable"
                onToggled: function (checked) {
                    if (!root.adapter)
                        return;
                    root.adapter.discoverable = checked;
                    root.adapter.pairable = checked;
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        // ---------------------------------------------------------------
        // Device list header
        // ---------------------------------------------------------------
        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "DEVICES"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.adapter && root.adapter.discovering ? "Scanning…  Stop" : "Scan"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.adapter !== null && root.adapter.enabled
                    onClicked: {
                        if (!root.adapter)
                            return;
                        if (root.adapter.discovering) {
                            root.stopScan();
                        } else {
                            root.scanOwned = true;
                            root.adapter.discovering = true;
                            scanTimer.restart();
                        }
                    }
                }
            }
        }

        Text {
            visible: root.deviceSnapshots.length === 0
            width: parent.width
            text: !root.adapter
                  ? "No Bluetooth adapter"
                  : !root.adapter.enabled
                    ? "Bluetooth is off"
                    : root.adapter.discovering ? "Scanning for devices…" : "No devices in range"
            color: Theme.outlineVariant
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        // ---------------------------------------------------------------
        // Connected
        // ---------------------------------------------------------------
        Text {
            visible: root.connectedDevices.length > 0
            text: "CONNECTED"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        Repeater {
            model: root.connectedDevices
            delegate: BluetoothDeviceRow {
                panel: root
                onActivated: function (device) { root.activate(device); }
                onForgotten: function (device) { root.forgetDevice(device); }
                onTrustToggled: function (device) { root.toggleTrust(device); }
            }
        }

        // ---------------------------------------------------------------
        // Saved
        // ---------------------------------------------------------------
        Text {
            visible: root.pairedDevices.length > 0
            text: "SAVED"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        Repeater {
            model: root.pairedDevices
            delegate: BluetoothDeviceRow {
                panel: root
                onActivated: function (device) { root.activate(device); }
                onForgotten: function (device) { root.forgetDevice(device); }
                onTrustToggled: function (device) { root.toggleTrust(device); }
            }
        }

        // ---------------------------------------------------------------
        // Available
        // ---------------------------------------------------------------
        Text {
            visible: root.availableDevices.length > 0
            text: "AVAILABLE"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        Repeater {
            model: root.availableDevices
            delegate: BluetoothDeviceRow {
                panel: root
                onActivated: function (device) { root.activate(device); }
                onForgotten: function (device) { root.forgetDevice(device); }
                onTrustToggled: function (device) { root.toggleTrust(device); }
            }
        }

        Text {
            visible: root.notice !== ""
            width: parent.width
            text: root.notice
            color: root.noticeIsError ? Theme.error : Theme.success
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Text {
            visible: root.adapter !== null && root.adapter.enabled
                     && root.connectedDevices.length === 0
                     && root.pairedDevices.length === 0
                     && root.availableDevices.length === 0
                     && root.adapter.discovering
            width: parent.width
            text: "This can take a few seconds. Make sure the device is in pairing mode."
            color: Theme.outlineVariant
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }
    }
}
