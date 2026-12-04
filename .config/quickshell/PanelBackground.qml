import QtQuick

Rectangle {
    id: root

    radius: Theme.panelRadius
    color: Theme.alpha(Theme.background, 0.985)
    border.width: 1
    border.color: Theme.alpha(Theme.primary, 0.28)

    Rectangle {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 1
        width: Math.max(0, parent.width - 56)
        height: 2
        radius: 1

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.75) }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.secondary, 0.75) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
