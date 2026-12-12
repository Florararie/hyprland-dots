import QtQuick
import "../core"
import "../services"

BarButton {
    id: root

    required property ShellState state

    icon: "\uf254"
    label: state.idleInhibit ? "ON" : "OFF"
    active: state.idleInhibit
    accent: Theme.secondary
    labelSize: Theme.fontSm
    contentSpacing: 5
    horizontalPadding: 7
    iconSize: 12

    onClicked: root.state.idleInhibit = !root.state.idleInhibit
}
