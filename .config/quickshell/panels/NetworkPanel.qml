import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "./NetworkUtils.js" as NetworkUtils
import "../core"
import "../components"

Item {
    id: root

    implicitWidth: 380
    // Long network and wired-detail sections scroll instead of overflowing.
    implicitHeight: Math.min(content.implicitHeight + Theme.panelPadding * 2, 620)

    property bool active: false
    property string passwordTarget: ""
    property string notice: ""
    property bool noticeIsError: false
    property string pendingSsid: ""
    property var pendingNetwork: null
    property bool detailsOpen: false

    NetworkProfiles {
        id: profiles
        active: root.active
    }

    // NetworkManager drops scan results when the scanner stops, so keep a
    // union of the access points seen during this panel session.
    property var lastNetworks: []

    property var wifiInfo: ({})
    property var wiredInfo: ({})
    // nmcli dropped GENERAL.SPEED from `device show`, so wired link rate comes
    // straight from sysfs. Wi-Fi rate comes from the scan instead.
    property int wiredSpeed: 0
    property var scanBySsid: ({})
    // Remembered so the panel can offer a direct reconnect after a drop.
    property string lastKnownSsid: ""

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

    readonly property var connectedWifi: {
        if (!wifiDevice)
            return null;
        var list = wifiDevice.networks.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected)
                return list[i];
        }
        return null;
    }

    readonly property var networks: {
        if (!wifiDevice)
            return [];
        return NetworkUtils.pickNetworks(wifiDevice.networks.values);
    }

    readonly property var displayNetworks: {
        if (!Networking.wifiEnabled)
            return [];
        var connectedName = connectedWifi ? connectedWifi.name : "";
        return lastNetworks.filter(function (network) {
            return network && typeof network.name === "string"
                   && network.name !== ""
                   && network.name !== root.pendingSsid
                   && network.name !== connectedName;
        }).sort(root.sortNetworks);
    }

    readonly property string connectivityText: {
        if (!connectedWifi && !wiredDevice)
            return Networking.wifiEnabled ? "Offline" : "Wi-Fi off";
        switch (Networking.connectivity) {
        case NetworkConnectivity.Full:
            return "Online";
        case NetworkConnectivity.Limited:
            return "Limited connection";
        case NetworkConnectivity.Portal:
            return "Sign-in required";
        case NetworkConnectivity.None:
            return "Offline";
        default:
            return Networking.wifiEnabled ? "Connecting…" : "Offline";
        }
    }

    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full
                                   || Networking.connectivity === NetworkConnectivity.Limited

    readonly property var activeWifi: pendingNetwork !== null ? pendingNetwork : connectedWifi
    readonly property string activeWifiName: root.activeWifi ? root.activeWifi.name : ""
    readonly property string activeBand: connectedWifi
                                         ? root.bandFor(connectedWifi.name)
                                         : ""
    readonly property bool detailsAvailable: connectedWifi !== null || wiredDevice !== null

    // A saved network that is still in range but not joined, preferred in the
    // order the user last used it. Null while connected, connecting or with
    // the radio off, so the card only appears when reconnecting makes sense.
    readonly property var reconnectTarget: {
        if (!Networking.wifiEnabled || connectedWifi !== null
                || root.pendingSsid !== "" || !root.wifiDevice)
            return null;
        var saved = root.lastNetworks.filter(function (item) {
            return item && item.known && !item.connected;
        });
        if (saved.length === 0)
            return null;
        if (root.lastKnownSsid !== "") {
            for (var i = 0; i < saved.length; i++) {
                if (saved[i].name === root.lastKnownSsid)
                    return saved[i];
            }
        }
        return saved.sort(root.sortNetworks)[0];
    }

    readonly property var detailRows: {
        var rows = [];
        var add = function (label, value) {
            if (value !== undefined && value !== null && value !== "")
                rows.push({ "label": label, "value": value });
        };

        if (connectedWifi) {
            add("Profile", wifiInfo.connection);
            add("Interface", wifiDevice ? wifiDevice.name : "");
            add("IP address", wifiInfo.ip);
            add("Gateway", wifiInfo.gateway);
            add("DNS", wifiInfo && wifiInfo.dns ? wifiInfo.dns.join(", ") : "");
            add("Band", activeBand);
            add("Link speed", root.rateFor(connectedWifi.name));
            add("Security", securityText(connectedWifi));
            add("MAC", wifiInfo.mac);
        } else if (wiredDevice) {
            add("Profile", wiredInfo.connection);
            add("Interface", wiredDevice.name);
            add("IP address", wiredInfo.ip || wiredDevice.address);
            add("Gateway", wiredInfo.gateway);
            add("DNS", wiredInfo && wiredInfo.dns ? wiredInfo.dns.join(", ") : "");
            add("Link speed", root.speedText(root.wiredSpeed));
            add("MAC", wiredInfo.mac);
        }

        return rows;
    }

    onNetworksChanged: {
        if (!Networking.wifiEnabled) {
            lastNetworks = [];
            return;
        }
        root.lastNetworks = NetworkUtils.mergeNetworks(root.lastNetworks,
                                                       root.networks);
    }

    onActiveChanged: {
        if (active) {
            if (wifiDevice) {
                wifiDevice.scannerEnabled = true;
                scanTimer.restart();
            }
            refreshDetails();
        } else {
            root.passwordTarget = "";
            root.detailsOpen = false;
            root.notice = "";
            profiles.notice = "";
        }
    }

    onConnectedWifiChanged: {
        if (connectedWifi) {
            var connectedName = connectedWifi.name;
            if (connectedWifi.known)
                root.lastKnownSsid = connectedName;
            root.lastNetworks = root.lastNetworks.filter(function (item) {
                return item.name !== connectedName;
            });
            root.pendingSsid = "";
            root.pendingNetwork = null;
            pendingTimer.stop();
            root.notice = "";
            root.noticeIsError = false;
        }
        root.refreshDetails();
    }

    Connections {
        target: root.wifiDevice

        function onScannerEnabledChanged() {
            if (root.wifiDevice && root.wifiDevice.scannerEnabled)
                return;
            if (root.wifiDevice && !bandProcess.running)
                bandProcess.running = true;
        }
    }

    Connections {
        target: root.pendingNetwork

        function onConnectionFailed(reason) {
            root.failConnection(reason);
        }

        function onStateChanged() {
            if (!root.pendingNetwork)
                return;
            if (root.pendingNetwork.state === ConnectionState.Connected) {
                root.pendingSsid = "";
                root.pendingNetwork = null;
                pendingTimer.stop();
                root.notice = "";
                root.noticeIsError = false;
            }
        }
    }

    Timer {
        id: noticeTimer
        interval: 6000
        onTriggered: root.notice = ""
    }

    Timer {
        id: pendingTimer
        interval: 35000
        onTriggered: {
            if (root.pendingSsid === "")
                return;
            root.noticeIsError = true;
            root.notice = "Connection to " + root.pendingSsid + " timed out";
            root.pendingSsid = "";
            root.pendingNetwork = null;
            noticeTimer.restart();
        }
    }

    Timer {
        id: detailTimer
        interval: 20000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshDetails()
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

    FileView {
        id: linkSpeedFile
        path: root.wiredDevice
              ? "/sys/class/net/" + root.wiredDevice.name + "/speed"
              : ""
        blockLoading: true
        watchChanges: false
        printErrors: false

        onLoaded: {
            var speed = parseInt(text());
            root.wiredSpeed = isFinite(speed) && speed > 0 ? speed : 0;
        }

        onPathChanged: root.wiredSpeed = 0
    }

    Process {
        id: wifiInfoProcess
        command: ["nmcli", "-t", "-f",
                  "GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR",
                  "device", "show", root.wifiDevice ? root.wifiDevice.name : ""]

        stdout: StdioCollector {
            onStreamFinished: root.wifiInfo = root.parseDeviceInfo(text)
        }
    }

    Process {
        id: wiredInfoProcess
        command: ["nmcli", "-t", "-f",
                  "GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,GENERAL.HWADDR",
                  "device", "show", root.wiredDevice ? root.wiredDevice.name : ""]

        stdout: StdioCollector {
            onStreamFinished: root.wiredInfo = root.parseDeviceInfo(text)
        }
    }

    Process {
        id: bandProcess
        command: ["nmcli", "-t", "-f", "SSID,FREQ,RATE", "device", "wifi",
                  "list", "--rescan", "no"]

        stdout: StdioCollector {
            onStreamFinished: root.scanBySsid = root.parseScan(text)
        }
    }

    function refreshDetails() {
        if (!root.active)
            return;
        if (root.connectedWifi && !wifiInfoProcess.running)
            wifiInfoProcess.running = true;
        if (root.wiredDevice && !wiredInfoProcess.running)
            wiredInfoProcess.running = true;
        if (root.wifiDevice && !bandProcess.running)
            bandProcess.running = true;
        profiles.refresh();
    }

    function parseDeviceInfo(text) {
        return NetworkUtils.parseDeviceInfo(text);
    }

    function parseScan(text) {
        return NetworkUtils.parseWifiScan(text);
    }

    function bandFor(name) {
        var entry = root.scanBySsid[name];
        return entry ? entry.band : "";
    }

    function rateFor(name) {
        var entry = root.scanBySsid[name];
        return entry ? entry.rate : "";
    }

    function speedText(speed) {
        return speed > 0 ? speed + " Mbps" : "";
    }

    function sortNetworks(a, b) {
        return NetworkUtils.sortNetworks(a, b);
    }

    function signalStrength(network) {
        return NetworkUtils.signalStrength(network);
    }

    function strengthText(network) {
        return NetworkUtils.strengthText(network);
    }

    function wifiGlyph(network) {
        return "\uf1eb";
    }

    function liveNetwork(name) {
        if (!wifiDevice)
            return null;
        var list = wifiDevice.networks.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].name === name)
                return list[i];
        }
        return null;
    }

    function pickSnapshot(snapshot) {
        var network = root.liveNetwork(snapshot.name);
        if (!network) {
            root.showNotice(snapshot.name + " is no longer in range", true);
            return;
        }
        if (network.connected) {
            root.showNotice("Connected to " + network.name, false);
            return;
        }
        root.pick(network);
    }

    function forgetSnapshot(snapshot) {
        var network = root.liveNetwork(snapshot.name);
        if (!network) {
            root.lastNetworks = root.lastNetworks.filter(function (item) {
                return item.name !== snapshot.name;
            });
            root.showNotice(snapshot.name + " is no longer in range", true);
            return;
        }
        root.forget(network);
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

    function networkMeta(network) {
        var parts = [];
        if (network.known)
            parts.push("Saved");
        parts.push(root.securityText(network));
        var band = root.bandFor(network.name);
        if (band)
            parts.push(band);
        return parts.join(" · ");
    }

    function activeDetailText() {
        var parts = [];
        if (connectedWifi) {
            if (wifiInfo.ip)
                parts.push(wifiInfo.ip);
            if (activeBand)
                parts.push(activeBand);
            parts.push(root.securityText(connectedWifi));
        } else if (wiredDevice) {
            if (wiredInfo.ip)
                parts.push(wiredInfo.ip);
            else if (wiredDevice.address)
                parts.push(wiredDevice.address);
            parts.push(wiredDevice.name);
        }
        return parts.join(" · ");
    }

    function showNotice(message, isError) {
        root.notice = message;
        root.noticeIsError = isError;
        noticeTimer.restart();
    }

    function clearPasswordField() {
        passwordPrompt.clear();
    }

    function beginConnect(network) {
        root.notice = "";
        root.passwordTarget = "";
        root.clearPasswordField();
        root.pendingSsid = network.name;
        root.pendingNetwork = network;
        pendingTimer.restart();
    }

    function pick(network) {
        root.notice = "";
        if (network.connected) {
            network.disconnect();
            return;
        }
        if (network.known || network.security === WifiSecurityType.Open) {
            root.beginConnect(network);
            network.connect();
            return;
        }
        root.clearPasswordField();
        root.passwordTarget = network.name;
        Qt.callLater(function () { passwordPrompt.focus(); });
    }

    function submitPassword(psk) {
        if (root.passwordTarget === "")
            return;
        var target = root.liveNetwork(root.passwordTarget);
        if (!target) {
            root.showNotice(root.passwordTarget + " is no longer in range", true);
            root.passwordTarget = "";
            return;
        }
        if (String(psk).trim() === "") {
            root.showNotice("Enter the password for " + target.name, true);
            return;
        }
        root.beginConnect(target);
        target.connectWithPsk(psk);
    }

    function cancelPassword() {
        root.passwordTarget = "";
        root.clearPasswordField();
    }

    function forget(network) {
        if (!network)
            return;
        var name = network.name;
        network.forget();
        root.lastNetworks = root.lastNetworks.filter(function (item) {
            return item.name !== name;
        });
        root.showNotice("Forgot " + name, false);
    }

    function disconnectWifi() {
        if (connectedWifi)
            connectedWifi.disconnect();
    }

    function disconnectWired() {
        if (wiredDevice)
            wiredDevice.disconnect();
    }

    function cancelPending() {
        if (root.pendingNetwork)
            root.pendingNetwork.disconnect();
        root.pendingSsid = "";
        root.pendingNetwork = null;
        pendingTimer.stop();
    }

    function failConnection(reason) {
        var target = root.pendingNetwork;
        root.pendingSsid = "";
        root.pendingNetwork = null;
        pendingTimer.stop();

        var message = "Connection failed";
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            message = "Wrong password or missing credentials";
            break;
        case ConnectionFailReason.WifiAuthTimeout:
            message = "Authentication timed out";
            break;
        case ConnectionFailReason.WifiClientDisconnected:
            message = "The access point dropped the connection";
            break;
        case ConnectionFailReason.WifiClientFailed:
            message = "Could not join the network";
            break;
        case ConnectionFailReason.WifiNetworkLost:
            message = "Network went out of range";
            break;
        }

        if (reason === ConnectionFailReason.NoSecrets && target) {
            root.clearPasswordField();
            root.passwordTarget = target.name;
            Qt.callLater(function () { passwordPrompt.focus(); });
        }
        root.showNotice(message, true);
    }

    function scan() {
        if (!wifiDevice)
            return;
        // A manual scan is a fresh snapshot; drop anything no longer in range.
        root.lastNetworks = root.networks.slice();
        wifiDevice.scannerEnabled = true;
        scanTimer.restart();
        bandProcess.running = true;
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
        // Only vertical movement: a stray horizontal offset after the content
        // is rebuilt (for example when Wi-Fi is toggled) would clip the right
        // edge of every row.
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds

    Column {
        id: content
        width: scroller.width
        spacing: 9

        PanelHeader {
            width: parent.width
            title: "Network"
            meta: root.connectivityText
        }

        // ---------------------------------------------------------------
        // Active connection
        // ---------------------------------------------------------------
        Text {
            visible: root.wiredDevice !== null || root.activeWifi !== null
            text: "CURRENT CONNECTION"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        NetworkWiredCard {
            device: root.wiredDevice
            info: root.wiredInfo
            onToggleDetails: root.detailsOpen = !root.detailsOpen
            onDisconnectRequested: root.disconnectWired()
        }

        NetworkWifiCard {
            visibleCard: root.activeWifi !== null
            name: root.activeWifiName
            detailText: root.activeDetailText()
            glyph: root.wifiGlyph(root.connectedWifi)
            pending: root.pendingSsid !== ""
            known: root.connectedWifi !== null && root.connectedWifi.known
            detailsAvailable: root.detailsAvailable
            onToggleDetails: root.detailsOpen = !root.detailsOpen
            onCancelPending: root.cancelPending()
            onDisconnectRequested: root.disconnectWifi()
            onForgetRequested: root.forget(root.connectedWifi)
        }

        // ---------------------------------------------------------------
        // Details
        // ---------------------------------------------------------------
        NetworkDetailsCard {
            available: root.detailsAvailable
            expanded: root.detailsOpen
            rows: root.detailRows
            onToggle: root.detailsOpen = !root.detailsOpen
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        // ---------------------------------------------------------------
        // Wi-Fi radio
        // ---------------------------------------------------------------
        Item {
            width: parent.width
            height: 30

            Text {
                id: toggleIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Networking.wifiEnabled ? "\uf1eb" : "\uf00d"
                color: Networking.wifiEnabled ? Theme.primary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(15)
            }

            Text {
                id: wifiLabel
                anchors.left: toggleIcon.right
                anchors.leftMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Text {
                anchors.left: wifiLabel.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: !Networking.wifiHardwareEnabled
                      ? "hardware switch off"
                      : (root.wifiDevice ? root.wifiDevice.name : "")
                color: Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Networking.wifiEnabled
                enabled: Networking.wifiHardwareEnabled
                accessibleName: "Wi-Fi"
                onToggled: function (checked) {
                    Networking.wifiEnabled = checked;
                    if (!checked) {
                        root.passwordTarget = "";
                        root.pendingSsid = "";
                        root.pendingNetwork = null;
                        root.lastNetworks = [];
                        pendingTimer.stop();
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        // Password prompt
        NetworkPasswordPrompt {
            id: passwordPrompt
            target: root.passwordTarget
            notice: root.notice
            noticeIsError: root.noticeIsError
            onSubmit: function (password) { root.submitPassword(password); }
            onCancel: root.cancelPassword()
        }

        Text {
            visible: root.notice !== "" && root.passwordTarget === ""
            width: parent.width
            text: root.notice
            color: root.noticeIsError ? Theme.error : Theme.success
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        NetworkReconnectCard {
            visibleCard: root.reconnectTarget !== null
            name: root.reconnectTarget ? root.reconnectTarget.name : ""
            meta: root.reconnectTarget ? root.networkMeta(root.reconnectTarget) : ""
            onReconnect: root.pickSnapshot(root.reconnectTarget)
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        NetworkProfilesSection {
            width: parent.width
            controller: profiles
        }

        // ---------------------------------------------------------------
        // Available networks
        // ---------------------------------------------------------------
        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "AVAILABLE NETWORKS"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.wifiDevice && root.wifiDevice.scannerEnabled
                      ? "Scanning…"
                      : "Scan"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.wifiDevice !== null && Networking.wifiEnabled
                    onClicked: root.scan()
                }
            }
        }

        Text {
            visible: !Networking.wifiHardwareEnabled
            width: parent.width
            text: "Wi-Fi hardware switch is off"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Text {
            visible: Networking.wifiHardwareEnabled
                     && !(root.wifiDevice && root.wifiDevice.scannerEnabled)
                     && root.displayNetworks.length === 0
            width: parent.width
            text: Networking.wifiEnabled ? "No networks found" : "Wi-Fi is disabled"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Repeater {
            model: root.displayNetworks

            delegate: NetworkRow {
                required property var modelData

                width: content.width
                network: modelData
                glyph: root.wifiGlyph(modelData)
                meta: root.networkMeta(modelData)
                strength: root.strengthText(modelData)
                onPick: root.pickSnapshot(modelData)
                onForget: root.forgetSnapshot(modelData)
            }
        }
        }
    }
}
