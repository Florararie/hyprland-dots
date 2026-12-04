import QtQuick

Item {
    id: root

    property bool checked: false
    property color accent: Theme.primary
    signal toggled(bool checked)

    implicitWidth: 36
    implicitHeight: 22

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: root.checked
               ? Theme.alpha(root.accent, 0.32)
               : Theme.alpha(Theme.onSurface, 0.09)
        border.width: 1
        border.color: root.checked
                      ? Theme.alpha(root.accent, 0.55)
                      : Theme.alpha(Theme.onSurface, 0.12)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Rectangle {
        width: 14
        height: 14
        radius: 4
        y: 4
        x: root.checked ? root.width - width - 4 : 4
        color: root.checked ? root.accent : Theme.onSurfaceVariant

        Behavior on x {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.checked = !root.checked;
            root.toggled(root.checked);
        }
    }
}
