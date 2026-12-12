import QtQuick
import "../core"

Rectangle {
    id: nav

    property var panel
    property string glyph: ""
    property string label: ""
    property string value: ""

    readonly property bool selected: panel.page === nav.value

    height: 34
    radius: 9
    color: selected
           ? Theme.alpha(Theme.primary, 0.12)
           : navTouch.containsMouse
             ? Theme.alpha(Theme.onSurface, 0.05)
             : "transparent"
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: nav.label
    Accessible.selected: nav.selected

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
            panel.page = nav.value;
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            panel.close();
            event.accepted = true;
        }
    }

    Rectangle {
        visible: nav.selected
        anchors.left: parent.left
        anchors.leftMargin: 1
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 16
        radius: 1
        color: Theme.primary
    }

    Rectangle {
        visible: nav.activeFocus
        anchors.fill: parent
        anchors.margins: -1
        radius: 10
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.7)
    }

    Text {
        id: navIcon
        anchors.left: parent.left
        anchors.leftMargin: 13
        anchors.verticalCenter: parent.verticalCenter
        text: nav.glyph
        color: nav.selected ? Theme.primary : Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(13)
    }

    Text {
        anchors.left: navIcon.right
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: nav.label
        color: nav.selected ? Theme.onSurface : Theme.onSurfaceVariant
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiBody
        font.weight: nav.selected ? Font.DemiBold : Font.Medium
    }

    MouseArea {
        id: navTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.page = nav.value
    }
}
