import QtQuick
import Quickshell
import "../core"

BarButton {
    id: root

    property bool seconds: true
    property bool clock24h: false
    signal opened()

    SystemClock {
        id: clock
        enabled: true
        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    label: Qt.formatDateTime(clock.date,
                             root.seconds
                             ? (root.clock24h ? "HH:mm:ss" : "h:mm:ss AP")
                             : (root.clock24h ? "HH:mm" : "h:mm AP"))
    labelSize: Theme.fontMd
    horizontalPadding: 9
    onClicked: root.opened()
}
