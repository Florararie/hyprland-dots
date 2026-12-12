import QtQuick
import "../core"

// One saved Wi-Fi profile in the priority list. The arrows rewrite that
// profile's NetworkManager autoconnect priority; the rest stay untouched.
Item {
    id: row

    property string name: ""
    property string meta: ""
    property bool active: false
    property int priority: 0
    property bool canMoveUp: false
    property bool canMoveDown: false
    property bool busy: false

    signal moveUp()
    signal moveDown()

    height: 46

    Accessible.role: Accessible.Button
    Accessible.name: row.name
    Accessible.description: row.meta + ", priority " + row.priority

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        // The row itself has no action; arrows handle priority.
        onClicked: {}
    }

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
        id: savedIcon
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf1eb"
        color: row.active ? Theme.success : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(15)
    }

    Column {
        anchors.left: savedIcon.right
        anchors.leftMargin: 9
        anchors.right: savedActions.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: row.name
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: row.meta
            color: row.active ? Theme.success : Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Row {
        id: savedActions
        anchors.right: parent.right
        anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            rightPadding: 6
            text: row.active ? "Connected" : "Priority " + row.priority
            color: row.active ? Theme.success : Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            horizontalAlignment: Text.AlignHCenter
            text: "\u2191"
            color: row.canMoveUp && !row.busy ? Theme.secondary
                                              : Theme.alpha(Theme.outlineVariant, 0.35)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(14)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                enabled: row.canMoveUp && !row.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: row.moveUp()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            horizontalAlignment: Text.AlignHCenter
            text: "\u2193"
            color: row.canMoveDown && !row.busy ? Theme.secondary
                                                : Theme.alpha(Theme.outlineVariant, 0.35)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(14)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                enabled: row.canMoveDown && !row.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: row.moveDown()
            }
        }
    }

}
