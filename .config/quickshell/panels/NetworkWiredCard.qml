import QtQuick
import "../core"

// The wired connection summary shown at the top of the network panel.
Rectangle {
    id: card

    property var device: null
    property var info: ({})

    signal toggleDetails()
    signal disconnectRequested()

    visible: card.device !== null
    width: parent ? parent.width : 0
    height: 56
    radius: 10
    color: touch.containsMouse
           ? Theme.alpha(Theme.onSurface, 0.06)
           : Theme.alpha(Theme.surfaceContainer, 0.65)
    border.width: 1
    border.color: Theme.alpha(Theme.primary, 0.22)

    Text {
        id: wiredIcon
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "\uef44"
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(15)
    }

    Column {
        anchors.left: wiredIcon.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: "Ethernet"
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: {
                var parts = [];
                if (card.info && card.info.ip)
                    parts.push(card.info.ip);
                if (card.device)
                    parts.push(card.device.name);
                return parts.join(" · ");
            }
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: !touch.containsMouse
        text: "Connected"
        color: Theme.success
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    Row {
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        visible: touch.containsMouse

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Details"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: card.toggleDetails()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Disconnect"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: card.disconnectRequested()
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.toggleDetails()
    }
}
