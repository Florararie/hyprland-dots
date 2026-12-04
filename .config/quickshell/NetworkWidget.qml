import QtQuick
import Quickshell.Networking

BarButton {
    id: root

    signal opened()

    readonly property bool wifi: Networking.wifiEnabled
    readonly property bool online: Networking.connectivity === NetworkConnectivity.Full
                                  || Networking.connectivity === NetworkConnectivity.Limited

    icon: wifi ? "\uf1eb" : "\uf00d"
    dimmed: !wifi || !online
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
