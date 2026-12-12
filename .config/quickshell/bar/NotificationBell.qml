import QtQuick
import "../core"
import "../services"

BarButton {
    id: root

    required property ShellState state
    signal opened()

    icon: state.dndActive ? "\uf1f6" : "\uf0f3"
    showDot: state.unread > 0 && !state.dndActive
    active: state.dndActive
    accent: Theme.warning
    dimmed: state.dndActive
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
