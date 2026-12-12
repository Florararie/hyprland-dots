import QtQuick
import Quickshell.Networking

BarButton {
    id: root

    signal opened()

    readonly property var wiredDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wired && devices[i].connected)
                return devices[i];
        }
        return null;
    }

    readonly property var wifiDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi)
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

    readonly property bool wired: wiredDevice !== null
    readonly property bool wifi: Networking.wifiEnabled
    readonly property bool wifiLinked: connectedWifi !== null
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full
                                  || Networking.connectivity === NetworkConnectivity.Limited

    // Wifi enabled but not joined deserves a slashed icon: the plain glyph is
    // reserved for an actual link, wired or wireless.
    icon: wired ? "\uef44" : (wifi ? "\uf1eb" : "\uf00d")
    iconStrikethrough: !wired && wifi && !wifiLinked
    dimmed: !online
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
