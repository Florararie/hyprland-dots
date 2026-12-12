import QtQuick
import "../core"

Item {
    id: root

    property bool checked: false
    property color accent: Theme.primary
    property string accessibleName: ""
    signal toggled(bool checked)

    implicitWidth: 36
    implicitHeight: 22
    activeFocusOnTab: true

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.accessibleName
    Accessible.checked: root.checked

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
            root.toggled(!root.checked);
            event.accepted = true;
        }
    }

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -3
        radius: 8
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(root.accent, 0.8)
    }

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
        // Do not assign root.checked here: it would break the caller's
        // `checked:` binding and leave the switch out of sync with its model.
        onClicked: root.toggled(!root.checked)
    }
}
