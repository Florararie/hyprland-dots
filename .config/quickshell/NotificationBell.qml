import QtQuick

BarButton {
    id: root

    required property ShellState state
    signal opened()

    icon: state.dnd ? "\uf1f6" : "\uf0f3"
    showDot: state.unread > 0 && !state.dnd
    active: state.dnd
    accent: Theme.warning
    dimmed: state.dnd
    horizontalPadding: 7
    iconSize: 14

    onClicked: root.opened()
}
