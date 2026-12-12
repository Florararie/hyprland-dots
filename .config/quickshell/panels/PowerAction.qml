import QtQuick
import "../core"

Item {
    id: root

    property string icon: ""
    property string label: ""
    property color accent: Theme.primary
    // Keyboard selection. Hover only tints; it never selects.
    property bool selected: false
    property int tileWidth: 56
    property int tileHeight: 54
    property int iconSize: 16
    property int labelSize: Theme.fontXs
    signal clicked()

    implicitWidth: tileWidth
    implicitHeight: tileHeight

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.selected: root.selected

    Rectangle {
        anchors.fill: parent
        radius: 11
        color: root.selected
               ? Theme.alpha(root.accent, 0.16)
               : actionTouch.containsMouse
                 ? Theme.alpha(root.accent, 0.13)
                 : Theme.alpha(Theme.onSurface, 0.03)
        border.width: root.selected ? 2 : 1
        border.color: root.selected
                      ? Theme.alpha(root.accent, 0.75)
                      : actionTouch.containsMouse
                        ? Theme.alpha(root.accent, 0.32)
                        : Theme.alpha(Theme.onSurface, 0.06)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Column {
        anchors.centerIn: parent
        width: root.width - 10
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            color: root.accent
            font.family: Theme.fontFamily
            font.pixelSize: root.iconSize
        }

        Text {
            width: parent.width
            text: root.label
            color: Theme.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
            horizontalAlignment: Text.AlignHCenter
            font.family: Theme.fontFamily
            font.pixelSize: root.labelSize
        }
    }

    MouseArea {
        id: actionTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
