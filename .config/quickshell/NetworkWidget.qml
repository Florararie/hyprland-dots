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

    readonly property bool wired: wiredDevice !== null
    readonly property bool wifi: Networking.wifiEnabled
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full
                                  || Networking.connectivity === NetworkConnectivity.Limited

    icon: wired ? "\uef44" : (wifi ? "\uf1eb" : "\uf00d")
    dimmed: !online
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
