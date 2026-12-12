import QtQuick
import "../core"

Item {
    id: root

    property string icon: ""
    property string label: ""
    property string status: ""
    property bool active: false
    property color accent: Theme.primary
    signal clicked()

    implicitWidth: 156
    implicitHeight: 48
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.description: root.status

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
            root.clicked();
            event.accepted = true;
        }
    }

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -2
        radius: 13
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(root.accent, 0.8)
    }

    Rectangle {
        anchors.fill: parent
        radius: 11
        color: root.active
               ? Theme.alpha(root.accent, 0.13)
               : tileTouch.containsMouse
                 ? Theme.alpha(Theme.onSurface, 0.055)
                 : Theme.alpha(Theme.onSurface, 0.03)
        border.width: 1
        border.color: root.active
                      ? Theme.alpha(root.accent, 0.34)
                      : Theme.alpha(Theme.onSurface, 0.06)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Text {
        id: tileIcon
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        color: root.active ? root.accent : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(16)
    }

    Column {
        anchors.left: tileIcon.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.label
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: root.status
            color: root.active ? root.accent : Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    MouseArea {
        id: tileTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.forceActiveFocus();
            root.clicked();
        }
    }
}
