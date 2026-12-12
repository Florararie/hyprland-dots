import QtQuick
import "../core"

// Recent-sender chip in the notification app rule picker.
Rectangle {
    id: root

    property string label: ""

    signal clicked()

    implicitWidth: chipLabel.implicitWidth + 20
    height: 28
    radius: 7
    color: touch.containsMouse
           ? Theme.alpha(Theme.onSurface, 0.09)
           : Theme.alpha(Theme.onSurface, 0.045)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.1)

    Accessible.role: Accessible.Button
    Accessible.name: "Add a rule for " + root.label

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Text {
        id: chipLabel
        anchors.centerIn: parent
        text: root.label
        color: Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
