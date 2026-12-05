import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Item {
    id: root

    implicitWidth: 350
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    property var passwordTarget: null
    property string password: ""
    property string notice: ""
    property bool active: false

    // NetworkManager drops scan results when the scanner stops, so keep the
    // last non-empty list around for display.
    property var lastNetworks: []

    property string localIp: ""
    property string band: ""
    property string detailIface: ""

    readonly property var wifiDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi)
                return devices[i];
        }
        return null;
    }

    readonly property var wiredDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wired && devices[i].connected)
                return devices[i];
        }
        return null;
    }

    readonly property var networks: {
        if (!wifiDevice)
            return [];

        var list = wifiDevice.networks.values.filter(function (network) {
            return network.name !== "";
        });

        list.sort(function (a, b) {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });

        return list.slice(0, 7);
    }

    readonly property var displayNetworks: networks.length > 0 ? networks : lastNetworks

    onNetworksChanged: {
        if (networks.length > 0)
            lastNetworks = networks;
    }

    onActiveChanged: {
        if (!wifiDevice)
            return;
        if (active) {
            wifiDevice.scannerEnabled = true;
            scanTimer.restart();
            root.refreshDetails();
        }
    }

    Timer {
        interval: 30000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshDetails()
    }

    Process {
        id: ipProcess
        command: ["nmcli", "-g", "IP4.ADDRESS", "device", "show", root.detailIface]

        stdout: StdioCollector {
            onStreamFinished: {
                var first = text.trim().split("\n")[0];
                root.localIp = first ? first.split("/")[0] : "";
            }
        }
    }

    Process {
        id: bandProcess
        command: ["nmcli", "-t", "-f", "IN-USE,FREQ", "device", "wifi",
                  "list", "--rescan", "no"]

        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.trim().split("\n");
                root.band = "";
                for (var i = 0; i < lines.length; i++) {
                    var parts = lines[i].split(":");
                    if (parts[0] === "*") {
                        root.band = root.bandFromFrequency(parts[1]);
                        break;
                    }
                }
            }
        }
    }

    readonly property var current: {
        var list = wifiDevice ? wifiDevice.networks.values : [];
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected)
                return list[i];
        }
        return null;
    }

    function securityText(network) {
        switch (network.security) {
        case WifiSecurityType.Open:       return "Open";
        case WifiSecurityType.WpaPsk:     return "WPA";
        case WifiSecurityType.Wpa2Psk:    return "WPA2";
        case WifiSecurityType.Sae:        return "WPA3";
        case WifiSecurityType.Owe:        return "OWE";
        case WifiSecurityType.StaticWep:
        case WifiSecurityType.DynamicWep: return "WEP";
        case WifiSecurityType.WpaEap:
        case WifiSecurityType.Wpa2Eap:    return "WPA Enterprise";
        case WifiSecurityType.Wpa3SuiteB192: return "WPA3";
        default:                          return "Secured";
        }
    }

    function bandFromFrequency(value) {
        var mhz = parseInt(value);
        if (!isFinite(mhz) || mhz <= 0)
            return "";
        if (mhz >= 5925)
            return "6 GHz";
        if (mhz >= 4900)
            return "5 GHz";
        return "2.4 GHz";
    }

    function refreshDetails() {
        if (!root.active || !root.wifiDevice || !root.wifiDevice.connected) {
            root.localIp = "";
            root.band = "";
            return;
        }
        root.detailIface = root.wifiDevice.name;
        if (!ipProcess.running)
            ipProcess.running = true;
        if (!bandProcess.running)
            bandProcess.running = true;
    }

    function strengthText(network) {
        var value = network.signalStrength;
        if (value <= 1)
            value = value * 100;
        return Math.round(value) + "%";
    }

    function pick(network) {
        root.notice = "";
        if (network.connected) {
            network.disconnect();
            return;
        }
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
            return;
        }
        root.passwordTarget = network;
        root.password = "";
        passwordInput.forceActiveFocus();
    }

    function submitPassword() {
        if (!root.passwordTarget)
            return;
        root.passwordTarget.connectWithPsk(root.password);
        root.passwordTarget = null;
        root.password = "";
    }

    Timer {
        id: scanTimer
        interval: 15000
        onTriggered: {
            // Stop the radio scan; results stay visible via lastNetworks.
            if (root.wifiDevice)
                root.wifiDevice.scannerEnabled = false;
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
            title: "Network"
            meta: root.current
                  ? root.current.name
                  : (root.wiredDevice
                     ? "Wired" + (root.wiredDevice.address !== ""
                                  ? " · " + root.wiredDevice.address : "")
                     : "Offline")
        }

        Item {
            visible: root.wiredDevice !== null
            width: parent.width
            height: 30

            Text {
                id: wiredIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "\uef44"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 14
            }

            Text {
                id: wiredLabel
                anchors.left: wiredIcon.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "Wired"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Text {
                anchors.left: wiredLabel.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.wiredDevice
                      ? root.wiredDevice.name
                        + (root.wiredDevice.address !== ""
                           ? " · " + root.wiredDevice.address : "")
                      : ""
                color: Theme.outlineVariant
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }

        Rectangle {
            visible: root.wiredDevice !== null
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Item {
            width: parent.width
            height: 30

            Text {
                id: wifiIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf1eb"
                color: Networking.wifiEnabled ? Theme.primary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: 14
            }

            Text {
                anchors.left: wifiIcon.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Networking.wifiEnabled
                onToggled: function (checked) {
                    Networking.wifiEnabled = checked;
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
                text: "NETWORKS"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                text: root.wifiDevice && root.wifiDevice.scannerEnabled ? "Scanning…" : "Scan"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.wifiDevice !== null
                    onClicked: {
                        if (root.wifiDevice) {
                            root.wifiDevice.scannerEnabled = true;
                            scanTimer.restart();
                        }
                    }
                }
            }
        }

        Text {
            visible: root.displayNetworks.length === 0
            width: parent.width
            text: Networking.wifiEnabled ? "No networks found" : "Wi-Fi is disabled"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Repeater {
            model: root.displayNetworks

            delegate: Rectangle {
                id: netRow
                required property var modelData

                width: content.width
                height: 46
                radius: 10
                color: netTouch.containsMouse
                       ? Theme.alpha(Theme.onSurface, 0.055)
                       : "transparent"
                border.width: netRow.modelData.connected ? 1 : 0
                border.color: Theme.alpha(Theme.primary, 0.30)

                Text {
                    id: netIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: netRow.modelData.security !== WifiSecurityType.Open
                          ? "\uf023"
                          : "\uf09c"
                    color: netRow.modelData.connected ? Theme.primary : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Column {
                    anchors.left: netIcon.right
                    anchors.leftMargin: 8
                    anchors.right: netStrength.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: netRow.modelData.name
                        color: netRow.modelData.connected ? Theme.primary : Theme.onSurface
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: netRow.modelData.connected
                                      ? Font.DemiBold
                                      : Font.Medium
                    }

                    Text {
                        width: parent.width
                        text: netRow.modelData.connected
                              ? "Connected"
                                + (root.localIp !== "" ? " · " + root.localIp : "")
                                + (root.band !== "" ? " · " + root.band : "")
                              : (netRow.modelData.known ? "Saved · " : "")
                                + root.securityText(netRow.modelData)
                        color: Theme.outlineVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Text {
                    id: netStrength
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.strengthText(netRow.modelData)
                    color: Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                MouseArea {
                    id: netTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.pick(netRow.modelData)
                }
            }
        }

        Rectangle {
            visible: root.passwordTarget !== null
            width: parent.width
            height: 42
            radius: 10
            color: Theme.alpha(Theme.surfaceContainer, 0.8)
            border.width: 1
            border.color: Theme.alpha(Theme.secondary, 0.5)

            TextInput {
                id: passwordInput
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 42
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                echoMode: TextInput.Password
                passwordCharacter: "•"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                clip: true
                onTextChanged: root.password = text
                onAccepted: root.submitPassword()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: passwordInput.text === ""
                    text: "Password for " + (root.passwordTarget
                          ? root.passwordTarget.name
                          : "")
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    width: parent.width
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 30
                height: 30
                radius: 8
                color: Theme.alpha(Theme.primary, 0.14)

                Text {
                    anchors.centerIn: parent
                    text: "\uf00c"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submitPassword()
                }
            }
        }

        Text {
            visible: root.notice !== ""
            width: parent.width
            text: root.notice
            color: Theme.warning
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }
    }
}
