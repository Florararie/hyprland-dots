import QtQuick
import "../core"

// One saved VPN or WireGuard profile. Activation is delegated to nmcli so the
// panel can cover every VPN backend NetworkManager knows about.
Item {
    id: row

    property string name: ""
    property string meta: ""
    property bool active: false
    property bool busy: false

    signal toggle()

    height: 46

    Accessible.role: Accessible.Button
    Accessible.name: row.name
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
        id: vpnIcon
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: "\uf023"
        color: row.active ? Theme.success : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(14)
    }

    Column {
        anchors.left: vpnIcon.right
        anchors.leftMargin: 10
        anchors.right: vpnAction.left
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

    Text {
        id: vpnAction
        anchors.right: parent.right
        anchors.rightMargin: 11
        anchors.verticalCenter: parent.verticalCenter
        text: row.busy ? "Working…" : (row.active ? "Disconnect" : "Connect")
        color: row.busy ? Theme.outlineVariant
                        : (row.active ? Theme.warning : Theme.secondary)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        enabled: !row.busy
        cursorShape: Qt.PointingHandCursor
        onClicked: row.toggle()
    }
}
