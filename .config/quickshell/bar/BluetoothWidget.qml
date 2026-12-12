import QtQuick
import Quickshell.Bluetooth

BarButton {
    id: root

    signal opened()

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool adapterEnabled: adapter !== null && adapter.enabled
    readonly property bool connected: adapter !== null && adapter.devices.values.some(
        function (device) { return device.connected; })

    icon: "\uf293"
    active: connected
    dimmed: !adapterEnabled
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
