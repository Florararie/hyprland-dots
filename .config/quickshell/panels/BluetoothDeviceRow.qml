import QtQuick
import "../core"

Item {
    id: row

    required property var modelData
    property var panel

    readonly property var device: modelData

    signal activated(var device)
    signal forgotten(var device)
    signal trustToggled(var device)

    readonly property int batteryPercent: row.device.batteryAvailable
                                          ? Math.round(row.device.battery * 100)
                                          : -1
    readonly property string batteryGlyph: {
        if (row.batteryPercent < 0)
            return "";
        if (row.batteryPercent >= 90)
            return "\uf240";
        if (row.batteryPercent >= 65)
            return "\uf241";
        if (row.batteryPercent >= 40)
            return "\uf242";
        if (row.batteryPercent >= 15)
            return "\uf243";
        return "\uf244";
    }

    width: parent ? parent.width : 0
    height: 44

    Accessible.role: Accessible.Button
    Accessible.name: row.panel ? row.panel.deviceLabel(row.device) : row.device.address
    Accessible.description: row.device.connected ? "Connected"
                            : row.device.paired ? "Paired" : "Available"

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: touch.containsMouse
               ? Theme.alpha(Theme.onSurface, 0.055)
               : row.device.connected
                 ? Theme.alpha(Theme.primary, 0.07)
                 : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Text {
        id: deviceIcon
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: row.panel ? row.panel.iconFor(row.device.icon) : "\uf293"
        color: row.device.connected ? Theme.primary : Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(14)
    }

    Column {
        anchors.left: deviceIcon.right
        anchors.leftMargin: 9
        anchors.right: trailing.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: row.panel ? row.panel.deviceLabel(row.device) : row.device.address
            color: row.device.connected ? Theme.primary : Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: row.device.connected ? Font.DemiBold : Font.Medium
        }

        Text {
            width: parent.width
            text: {
                var parts = [];
                if (row.device.pairing)
                    parts.push("Pairing…");
                else if (row.device.connecting)
                    parts.push("Connecting…");
                else if (row.device.connected)
                    parts.push("Connected");
                else if (row.device.paired)
                    parts.push("Paired");
                else
                    parts.push("Available");
                return parts.join(" · ");
            }
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Item {
        id: trailing
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(stateLabel.width, actions.width)
        height: 18

        Row {
            id: stateLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5
            visible: !touch.containsMouse && row.batteryPercent >= 0

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: row.batteryGlyph
                color: row.batteryPercent <= 15 ? Theme.error
                       : row.batteryPercent <= 30 ? Theme.warning
                       : Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: row.batteryPercent + "%"
                color: row.batteryPercent <= 15 ? Theme.error
                       : row.batteryPercent <= 30 ? Theme.warning
                       : Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }

        Row {
            id: actions
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            visible: touch.containsMouse

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: row.panel ? row.panel.actionText(row.device)
                                : (row.device.connected ? "Disconnect" : "Connect")
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Text {
                visible: row.device.paired
                anchors.verticalCenter: parent.verticalCenter
                text: row.device.trusted ? "Untrust" : "Trust"
                color: row.device.trusted ? Theme.tertiary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.trustToggled(row.device)
                }
            }

            Text {
                visible: row.device.paired && !row.device.connected
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf1f8"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: row.forgotten(row.device)
                }
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.activated(row.device)
    }
}
