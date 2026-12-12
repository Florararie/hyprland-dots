import QtQuick
import "../core"

// One access point in the "Available networks" list. Shows the signal
// strength at rest and swaps to Connect / Forget actions on hover.
Item {
    id: row

    property var network: null
    property string meta: ""
    property string strength: ""
    property string glyph: "\uf1eb"

    signal pick()
    signal forget()

    height: 46

    Accessible.role: Accessible.Button
    Accessible.name: row.network ? row.network.name : ""
    Accessible.description: row.meta

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: touch.containsMouse
               ? Theme.alpha(Theme.onSurface, 0.055)
               : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Text {
        id: netIcon
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: row.glyph
        color: row.network && row.network.known ? Theme.secondary
                                                : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(15)
    }

    Column {
        anchors.left: netIcon.right
        anchors.leftMargin: 9
        anchors.right: netTrailing.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: row.network ? row.network.name : ""
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: row.meta
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Item {
        id: netTrailing
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(netSignal.width, netActions.width)
        height: 18

        Text {
            id: netSignal
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !touch.containsMouse
            text: row.strength
            color: Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Row {
            id: netActions
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            visible: touch.containsMouse

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Connect"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Text {
                visible: row.network !== null && row.network.known
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf1f8"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.forget()
                }
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.pick()
    }
}
