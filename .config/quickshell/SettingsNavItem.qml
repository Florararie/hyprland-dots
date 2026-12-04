import QtQuick

Rectangle {
    id: nav

    property var panel
    property string glyph: ""
    property string label: ""
    property string value: ""

    width: 174
    height: 36
    radius: 8
    color: panel.page === nav.value
           ? Theme.alpha(Theme.primary, 0.13)
           : navTouch.containsMouse
             ? Theme.alpha(Theme.onSurface, 0.05)
             : "transparent"

    Text {
        id: navIcon
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        text: nav.glyph
        color: panel.page === nav.value ? Theme.primary : Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Text {
        anchors.left: navIcon.right
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: nav.label
        color: panel.page === nav.value ? Theme.onSurface : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
        font.weight: panel.page === nav.value ? Font.DemiBold : Font.Medium
    }

    MouseArea {
        id: navTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: panel.page = nav.value
    }
}
