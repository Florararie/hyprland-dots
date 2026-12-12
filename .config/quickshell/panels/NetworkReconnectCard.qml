import QtQuick
import "../core"

// Shown when a saved network is in range but the connection dropped. One
// click rejoins it without hunting through the available-networks list.
Rectangle {
    id: card

    property string name: ""
    property string meta: ""
    property bool visibleCard: false

    signal reconnect()

    visible: card.visibleCard
    width: parent ? parent.width : 0
    height: 50
    radius: 10
    color: touch.containsMouse
           ? Theme.alpha(Theme.onSurface, 0.06)
           : Theme.alpha(Theme.surfaceContainer, 0.65)
    border.width: 1
    border.color: Theme.alpha(Theme.warning, 0.30)

    Text {
        id: reconnectIcon
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf071"
        color: Theme.warning
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(15)
    }

    Column {
        anchors.left: reconnectIcon.right
        anchors.leftMargin: 10
        anchors.right: reconnectButton.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: card.name
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: card.meta !== "" ? card.meta : "Not connected"
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Text {
        id: reconnectButton
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "Reconnect"
        color: Theme.secondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs

        MouseArea {
            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: card.reconnect()
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.reconnect()
    }
}
